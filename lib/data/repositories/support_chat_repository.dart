import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/notification_item.dart';
import '../models/support_chat.dart';
import '../models/user_profile.dart';
import '../services/notification_service.dart';
import 'user_repository.dart';

class SupportChatRepository {
  SupportChatRepository(this._firestore, this._notifications, this._users);

  final FirebaseFirestore _firestore;
  final NotificationService _notifications;
  final UserRepository _users;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('supportChats');

  Stream<List<SupportChat>> watchAllChats() {
    return _chats
        .orderBy('updatedAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => SupportChat.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Stream<SupportChat?> watchChat(String userId) {
    return _chats
        .doc(userId)
        .snapshots()
        .map(
          (doc) => doc.exists ? SupportChat.fromMap(doc.id, doc.data()!) : null,
        );
  }

  Stream<List<SupportMessage>> watchMessages(String userId) {
    return _chats
        .doc(userId)
        .collection('messages')
        .orderBy('createdAt')
        .limit(200)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => SupportMessage.fromMap(d.id, d.data()))
              .toList(),
        );
  }

  Future<void> sendMessage({
    required UserProfile sender,
    required String chatUserId,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final now = DateTime.now();
    final chatRef = _chats.doc(chatUserId);
    final msgRef = chatRef.collection('messages').doc();
    final isAdmin = sender.isAdmin;
    final user = isAdmin ? await _users.fetch(chatUserId) : sender;

    final batch = _firestore.batch();
    batch.set(chatRef, {
      'userId': chatUserId,
      'userName': user?.name ?? '',
      'userRole': (user?.role ?? UserRole.farmer).name,
      'lastMessage': trimmed,
      'updatedAt': Timestamp.fromDate(now),
      if (isAdmin)
        'unreadForUser': FieldValue.increment(1)
      else
        'unreadForAdmin': FieldValue.increment(1),
    }, SetOptions(merge: true));
    batch.set(
      msgRef,
      SupportMessage(
        id: msgRef.id,
        senderId: sender.uid,
        senderName: sender.name,
        senderRole: sender.role,
        text: trimmed,
        createdAt: now,
      ).toMap(),
    );
    await batch.commit();

    if (isAdmin) {
      await _notifications.push(
        userId: chatUserId,
        title: 'হেল্প সাপোর্ট',
        body: trimmed,
        type: AppNotificationType.supportMessage,
        route: '/support',
      );
    } else {
      final adminUids = await _users.fetchAdminUids();
      for (final adminUid in adminUids) {
        await _notifications.push(
          userId: adminUid,
          title: 'নতুন সাপোর্ট মেসেজ',
          body: '${sender.name}: $trimmed',
          type: AppNotificationType.supportMessage,
          route: '/admin/support/${sender.uid}',
        );
      }
    }
  }

  Future<void> markRead({
    required String chatUserId,
    required bool asAdmin,
  }) async {
    await _chats.doc(chatUserId).set({
      asAdmin ? 'unreadForAdmin' : 'unreadForUser': 0,
    }, SetOptions(merge: true));
  }
}
