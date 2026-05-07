import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/support_chat.dart';
import '../../../data/services/providers.dart';

final adminSupportChatsProvider = StreamProvider.autoDispose<List<SupportChat>>(
  (ref) {
    return ref.watch(supportChatRepositoryProvider).watchAllChats();
  },
);

final supportChatProvider = StreamProvider.autoDispose
    .family<SupportChat?, String>((ref, userId) {
      return ref.watch(supportChatRepositoryProvider).watchChat(userId);
    });

final supportMessagesProvider = StreamProvider.autoDispose
    .family<List<SupportMessage>, String>((ref, userId) {
      return ref.watch(supportChatRepositoryProvider).watchMessages(userId);
    });
