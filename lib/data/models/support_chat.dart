import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_profile.dart';

class SupportChat {
  const SupportChat({
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.updatedAt,
    this.lastMessage = '',
    this.unreadForAdmin = 0,
    this.unreadForUser = 0,
  });

  final String userId;
  final String userName;
  final UserRole userRole;
  final DateTime updatedAt;
  final String lastMessage;
  final int unreadForAdmin;
  final int unreadForUser;

  factory SupportChat.fromMap(String id, Map<String, dynamic> m) {
    return SupportChat(
      userId: id,
      userName: m['userName'] as String? ?? '',
      userRole: roleFromString(m['userRole'] as String?),
      updatedAt: (m['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastMessage: m['lastMessage'] as String? ?? '',
      unreadForAdmin: (m['unreadForAdmin'] as num?)?.toInt() ?? 0,
      unreadForUser: (m['unreadForUser'] as num?)?.toInt() ?? 0,
    );
  }
}

class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.text,
    required this.createdAt,
  });

  final String id;
  final String senderId;
  final String senderName;
  final UserRole senderRole;
  final String text;
  final DateTime createdAt;

  bool get fromAdmin => senderRole == UserRole.admin;

  factory SupportMessage.fromMap(String id, Map<String, dynamic> m) {
    return SupportMessage(
      id: id,
      senderId: m['senderId'] as String? ?? '',
      senderName: m['senderName'] as String? ?? '',
      senderRole: roleFromString(m['senderRole'] as String?),
      text: m['text'] as String? ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'senderName': senderName,
    'senderRole': senderRole.name,
    'text': text,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}
