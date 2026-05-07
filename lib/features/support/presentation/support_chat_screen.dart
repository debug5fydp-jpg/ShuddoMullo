import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/support_chat.dart';
import '../../../data/services/providers.dart';
import '../providers/support_providers.dart';

class SupportChatScreen extends ConsumerStatefulWidget {
  const SupportChatScreen({super.key, this.userId});

  final String? userId;

  @override
  ConsumerState<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends ConsumerState<SupportChatScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(String chatUserId) async {
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(supportChatRepositoryProvider)
          .sendMessage(sender: me, chatUserId: chatUserId, text: text);
      _controller.clear();
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final chatUserId = widget.userId ?? me?.uid ?? '';
    final isAdminView = me?.isAdmin == true && widget.userId != null;
    final messages = ref.watch(supportMessagesProvider(chatUserId));
    final chat = ref.watch(supportChatProvider(chatUserId)).valueOrNull;

    ref.listen(supportMessagesProvider(chatUserId), (_, next) {
      next.whenData((_) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_scroll.hasClients) return;
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        });
      });
    });

    if (chatUserId.isNotEmpty) {
      ref
          .read(supportChatRepositoryProvider)
          .markRead(chatUserId: chatUserId, asAdmin: isAdminView);
    }

    return AppScaffold(
      title: isAdminView
          ? (chat?.userName.isNotEmpty == true
                ? chat!.userName
                : tr('সাপোর্ট চ্যাট', 'Support chat'))
          : tr('হেল্প সাপোর্ট', 'Help Support'),
      scrollable: false,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.accentBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.accentLight),
            ),
            child: Text(
              isAdminView
                  ? tr('ইউজারের সমস্যার উত্তর দিন', 'Reply to this user')
                  : tr(
                      'আপনার সমস্যা লিখুন। অ্যাডমিন যত দ্রুত সম্ভব উত্তর দেবেন।',
                      'Write your issue. Admin will reply as soon as possible.',
                    ),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  Center(child: Text(tr('ত্রুটি: $e', 'Error: $e'))),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Text(
                      tr('এখনও কোনো মেসেজ নেই', 'No messages yet'),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  );
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.only(bottom: 12),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final msg = items[index];
                    final mine = msg.senderId == me?.uid;
                    return _MessageBubble(message: msg, mine: mine);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  decoration: InputDecoration(
                    hintText: tr('মেসেজ লিখুন', 'Write a message'),
                    prefixIcon: const Icon(Icons.chat_bubble_outline),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending || chatUserId.isEmpty
                    ? null
                    : () => _send(chatUserId),
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.mine});

  final SupportMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          color: mine ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: mine ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Text(
                message.fromAdmin
                    ? tr('অ্যাডমিন', 'Admin')
                    : message.senderName,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            Text(
              message.text,
              style: TextStyle(
                color: mine ? Colors.white : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              formatTime12(message.createdAt),
              style: TextStyle(
                color: mine ? Colors.white70 : AppColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
