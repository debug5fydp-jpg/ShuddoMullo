import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/nid_image_viewer.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/notification_item.dart';
import '../../../data/models/order.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';
import '../providers/admin_providers.dart';

/// Admin drill-down for a single user. Reached from `/admin/users/:uid`.
/// Shows the shared profile plus role-specific stats and a short recent-
/// activity list (last 5 crops for farmers, last 5 orders for buyers).
/// Block/unblock lives here as the sole entry point so the user list can
/// stay tidy — the list tile shows the "blocked" badge but the action
/// itself is confirmed on this screen.
class AdminUserDetailScreen extends ConsumerWidget {
  const AdminUserDetailScreen({super.key, required this.uid});
  final String uid;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    Color? confirmColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('বাতিল', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: confirmColor ?? AppColors.accent,
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(adminUserProvider(uid));

    return userAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text(tr('ব্যবহারকারী', 'User'))),
        body: Center(child: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      ),
      data: (user) {
        if (user == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: Text(tr('ব্যবহারকারী', 'User'))),
            body: Center(
              child: Text(tr('ব্যবহারকারী পাওয়া যায়নি', 'User not found')),
            ),
          );
        }

        return AppScaffold(
          title: user.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _HeroPanel(user: user),
              const SizedBox(height: 16),

              _SectionCard(
                title: tr('মূল তথ্য', 'Basic info'),
                children: [
                  _KV(
                    label: tr('গ্রাম', 'Village'),
                    value: user.village.isEmpty ? '—' : user.village,
                  ),
                  _KV(
                    label: tr('ইউনিয়ন', 'Union'),
                    value: user.union.isEmpty ? '—' : user.union,
                  ),
                  _KV(
                    label: tr('তৈরি হয়েছে', 'Created'),
                    value: formatDateBn(user.createdAt),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              _SectionCard(
                title: tr('পরিচয় ও আর্থিক', 'Identity & finance'),
                children: [
                  _KV(
                    label: tr('এনআইডি নম্বর', 'NID number'),
                    value: (user.nidNumber == null || user.nidNumber!.isEmpty)
                        ? '—'
                        : Bn.d(user.nidNumber),
                  ),
                  if (user.nidImageUrl != null && user.nidImageUrl!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              tr('এনআইডি ছবি', 'NID image'),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: NidImageThumbnail(
                                imageUrl: user.nidImageUrl!,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  _KV(
                    label: tr('এনআইডি যাচাই', 'NID verification'),
                    value: user.nidVerified
                        ? tr('যাচাইকৃত', 'Verified')
                        : tr('অযাচাইকৃত', 'Unverified'),
                    accent: user.nidVerified
                        ? AppColors.statusCompleted
                        : AppColors.statusDiscussion,
                  ),
                  _KV(
                    label: 'bKash',
                    value:
                        (user.bkashNumber == null || user.bkashNumber!.isEmpty)
                        ? '—'
                        : Bn.d(user.bkashNumber),
                  ),
                  _KV(
                    label: 'Nagad',
                    value:
                        (user.nagadNumber == null || user.nagadNumber!.isEmpty)
                        ? '—'
                        : Bn.d(user.nagadNumber),
                  ),
                  _KV(
                    label: tr('ব্যাংক অ্যাকাউন্ট', 'Bank account'),
                    value:
                        (user.bankAccount == null || user.bankAccount!.isEmpty)
                        ? '—'
                        : Bn.d(user.bankAccount),
                  ),
                  if (user.isFarmer)
                    _KV(
                      label: tr('মোট জমি', 'Total land'),
                      value: user.totalLandAcres == null
                          ? '—'
                          : Bn.acres(user.totalLandAcres!),
                    ),
                ],
              ),

              if (user.isBuyer) ...[
                const SizedBox(height: 12),
                _SectionCard(
                  title: tr('ক্রেতা পরিসংখ্যান', 'Buyer stats'),
                  children: [
                    _KV(
                      label: tr('মোট অর্ডার', 'Total orders'),
                      value: Bn.d(user.totalOrders),
                    ),
                    _KV(
                      label: tr('রেটিং', 'Rating'),
                      value: user.rating > 0
                          ? '${Bn.d(user.rating.toStringAsFixed(1))} / ${tr('৫', '5')}'
                          : '—',
                    ),
                    _KV(
                      label: tr('সফলতার হার', 'Success rate'),
                      value: user.successRate > 0
                          ? '${Bn.d(user.successRate)}%'
                          : '—',
                    ),
                  ],
                ),
              ],

              if (user.isFarmer) ...[
                const SizedBox(height: 12),
                _RecentCropsCard(farmerId: user.uid),
              ] else if (user.isBuyer) ...[
                const SizedBox(height: 12),
                _RecentOrdersCard(buyerId: user.uid),
              ],

              const SizedBox(height: 20),

              // NID verify/unverify — skipped for admin accounts, which
              // don't need NID to transact. Only shown when the user has
              // uploaded a NID image so admins aren't verifying blank
              // profiles.
              if (!user.isAdmin)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: OrganicButton(
                    icon: user.nidVerified
                        ? Icons.remove_moderator_outlined
                        : Icons.verified_user_outlined,
                    label: user.nidVerified
                        ? tr('যাচাই বাতিল করুন', 'Revoke verification')
                        : tr('NID যাচাই করুন', 'Verify NID'),
                    size: OrganicButtonSize.large,
                    fullWidth: true,
                    variant: user.nidVerified
                        ? OrganicButtonVariant.warning
                        : OrganicButtonVariant.primary,
                    onPressed: () async {
                      final verifying = !user.nidVerified;
                      final hasImage = (user.nidImageUrl ?? '').isNotEmpty;
                      if (verifying && !hasImage) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              tr(
                                'এই ব্যবহারকারী এখনো NID ছবি আপলোড করেননি',
                                'This user has not uploaded a NID image yet',
                              ),
                            ),
                          ),
                        );
                        return;
                      }
                      final ok = await _confirm(
                        context,
                        title: verifying
                            ? tr('NID যাচাই করবেন?', 'Verify NID?')
                            : tr('যাচাই বাতিল করবেন?', 'Revoke verification?'),
                        message: verifying
                            ? tr(
                                'যাচাইকৃত হওয়ার পর ব্যবহারকারী লিস্টিং/অর্ডার/ট্রিপ করতে পারবেন।',
                                'Once verified the user will be able to list, order, and create trips.',
                              )
                            : tr(
                                'যাচাই বাতিল হলে ব্যবহারকারী আর লিস্টিং/অর্ডার করতে পারবেন না।',
                                'Once revoked the user will no longer be able to list or order.',
                              ),
                        confirmLabel: verifying
                            ? tr('যাচাই করুন', 'Verify')
                            : tr('বাতিল করুন', 'Revoke'),
                        confirmColor: verifying
                            ? AppColors.accent
                            : AppColors.error,
                      );
                      if (!ok) return;
                      await ref
                          .read(authRepositoryProvider)
                          .setNidVerified(user.uid, verifying);

                      // Ping the user about the verdict so they don't
                      // have to poll their profile. Wrapped in try/catch
                      // so a transient FCM blip doesn't undo the flag
                      // change we just persisted.
                      try {
                        await ref
                            .read(notificationServiceProvider)
                            .push(
                              userId: user.uid,
                              title: verifying
                                  ? tr('NID যাচাইকৃত ✓', 'NID verified ✓')
                                  : tr(
                                      'NID যাচাই বাতিল',
                                      'NID verification revoked',
                                    ),
                              body: verifying
                                  ? tr(
                                      'আপনি এখন লিস্টিং, অর্ডার ও ট্রিপ করতে পারবেন।',
                                      'You can now list, order, and create trips.',
                                    )
                                  : tr(
                                      'আপনার NID যাচাই বাতিল করা হয়েছে। অ্যাডমিনের সাথে যোগাযোগ করুন।',
                                      'Your NID verification was revoked. Please contact an admin.',
                                    ),
                              type: AppNotificationType.priceAlert,
                              route: '/nid-verification',
                            );
                      } on Object catch (e) {
                        debugPrint(
                          '[admin_user_detail] user notify failed: $e',
                        );
                      }

                      ref.invalidate(adminUserProvider(uid));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            verifying
                                ? tr('NID যাচাইকৃত হয়েছে', 'NID verified')
                                : tr(
                                    'যাচাই বাতিল হয়েছে',
                                    'Verification revoked',
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

              OrganicButton(
                icon: user.blocked ? Icons.lock_open : Icons.block,
                label: user.blocked
                    ? tr('আনব্লক করুন', 'Unblock')
                    : tr('ব্লক করুন', 'Block'),
                variant: user.blocked
                    ? OrganicButtonVariant.primary
                    : OrganicButtonVariant.destructive,
                size: OrganicButtonSize.large,
                fullWidth: true,
                onPressed: () async {
                  final blocking = !user.blocked;
                  final ok = await _confirm(
                    context,
                    title: blocking
                        ? tr('ব্যবহারকারীকে ব্লক করবেন?', 'Block this user?')
                        : tr(
                            'ব্যবহারকারীকে আনব্লক করবেন?',
                            'Unblock this user?',
                          ),
                    message: blocking
                        ? tr(
                            'ব্লক করলে এই ব্যবহারকারী অ্যাপ ব্যবহার করতে পারবেন না।',
                            'Once blocked this user cannot use the app.',
                          )
                        : tr(
                            'আনব্লক করলে এই ব্যবহারকারী আবার অ্যাপ ব্যবহার করতে পারবেন।',
                            'Once unblocked this user can use the app again.',
                          ),
                    confirmLabel: blocking
                        ? tr('ব্লক করুন', 'Block')
                        : tr('আনব্লক করুন', 'Unblock'),
                    confirmColor: blocking ? AppColors.error : AppColors.accent,
                  );
                  if (!ok) return;
                  await ref
                      .read(authRepositoryProvider)
                      .setBlocked(user.uid, blocking);

                  try {
                    await ref
                        .read(notificationServiceProvider)
                        .push(
                          userId: user.uid,
                          title: blocking
                              ? tr(
                                  'অ্যাকাউন্ট গ্রহণ করা হয়নি',
                                  'Account was not accepted',
                                )
                              : tr(
                                  'অ্যাকাউন্ট গ্রহণ করা হয়েছে',
                                  'Account accepted',
                                ),
                          body: blocking
                              ? tr(
                                  'আপনার দেওয়া তথ্য বা NID-তে ভুল ছিল। তথ্য ঠিক করে আবার জমা দিন।',
                                  'There was an issue with your submitted information or NID. Please correct it and submit again.',
                                )
                              : tr(
                                  'আপনার তথ্য যাচাই করা হয়েছে। এখন আপনি অ্যাপ ব্যবহার করতে পারবেন।',
                                  'Your information has been reviewed. You can now use the app.',
                                ),
                          type: AppNotificationType.nidReview,
                          route: blocking ? '/nid-verification' : null,
                        );
                  } on Object catch (e) {
                    debugPrint('[admin_user_detail] block notify failed: $e');
                  }

                  ref.invalidate(adminUserProvider(uid));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        blocking
                            ? tr(
                                'ব্যবহারকারী ব্লক করা হয়েছে',
                                'User has been blocked',
                              )
                            : tr(
                                'ব্যবহারকারী আনব্লক করা হয়েছে',
                                'User has been unblocked',
                              ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Hero panel ────────────────────────────────────────────────────────────

class _HeroPanel extends StatelessWidget {
  const _HeroPanel({required this.user});
  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final roleLabel = switch (user.role) {
      UserRole.farmer => tr('কৃষক', 'Farmer'),
      UserRole.buyer => tr('ব্যবসায়ী / ক্রেতা', 'Trader / Buyer'),
      UserRole.admin => tr('অ্যাডমিন', 'Admin'),
    };
    final photo = user.profilePhotoUrl;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipOval(
            child: SizedBox(
              width: 72,
              height: 72,
              child: (photo != null && photo.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: photo,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: AppColors.border,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: AppColors.accent,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    )
                  : Container(
                      color: AppColors.accent,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        roleLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (user.blocked) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.statusRejectedBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          tr('ব্লকড', 'Blocked'),
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                if (user.email != null && user.email!.isNotEmpty)
                  Row(
                    children: [
                      const Icon(
                        Icons.email_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          user.email!,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                if (user.phone.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.phone,
                          size: 14,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          Bn.d(user.phone),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Recent activity ───────────────────────────────────────────────────────

class _RecentCropsCard extends ConsumerWidget {
  const _RecentCropsCard({required this.farmerId});
  final String farmerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cropsAsync = ref.watch(adminCropsStreamProvider);
    final mine =
        (cropsAsync.valueOrNull ?? const <Crop>[])
            .where((c) => c.farmerId == farmerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recent = mine.take(5).toList();
    return _SectionCard(
      title: tr('সাম্প্রতিক লিস্টিং', 'Recent listings'),
      children: recent.isEmpty
          ? [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  tr('কোনো লিস্টিং নেই', 'No listings'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ]
          : [
              for (final c in recent)
                InkWell(
                  onTap: () => context.push('/admin/listings/${c.id}'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${c.cropName} • ${c.variety}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${Bn.kg(c.quantityKg)} • '
                                '${timeAgoBn(c.createdAt)}',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
    );
  }
}

class _RecentOrdersCard extends ConsumerWidget {
  const _RecentOrdersCard({required this.buyerId});
  final String buyerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(adminOrdersStreamProvider);
    final mine =
        (ordersAsync.valueOrNull ?? const <PurchaseOrder>[])
            .where((o) => o.buyerId == buyerId)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recent = mine.take(5).toList();
    return _SectionCard(
      title: tr('সাম্প্রতিক অর্ডার', 'Recent orders'),
      children: recent.isEmpty
          ? [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  tr('কোনো অর্ডার নেই', 'No orders'),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ]
          : [
              for (final o in recent)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${o.cropName} • ${Bn.kg(o.quantityKg)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${Bn.taka(o.totalAmount)} • '
                              '${timeAgoBn(o.createdAt)}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _OrderStatusBadge(status: o.status),
                    ],
                  ),
                ),
            ],
    );
  }
}

class _OrderStatusBadge extends StatelessWidget {
  const _OrderStatusBadge({required this.status});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = switch (status) {
      OrderStatus.pending => (
        tr('অপেক্ষমাণ', 'Pending'),
        AppColors.statusPending,
        AppColors.statusPendingBg,
      ),
      OrderStatus.discussion => (
        tr('আলোচনা', 'Discussion'),
        AppColors.statusDiscussion,
        AppColors.statusDiscussionBg,
      ),
      OrderStatus.accepted => (
        tr('গৃহীত', 'Accepted'),
        AppColors.statusCompleted,
        AppColors.statusCompletedBg,
      ),
      OrderStatus.rejected => (
        tr('প্রত্যাখ্যাত', 'Rejected'),
        AppColors.error,
        AppColors.statusRejectedBg,
      ),
      OrderStatus.pickup => (
        tr('পিক-আপ', 'Pickup'),
        AppColors.statusPickup,
        AppColors.statusPickupBg,
      ),
      OrderStatus.transport => (
        tr('পরিবহনে', 'In transit'),
        AppColors.statusTransport,
        AppColors.statusTransportBg,
      ),
      OrderStatus.completed => (
        tr('সম্পন্ন', 'Completed'),
        AppColors.statusCompleted,
        AppColors.statusCompletedBg,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }
}

class _KV extends StatelessWidget {
  const _KV({required this.label, required this.value, this.accent});
  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: accent ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
