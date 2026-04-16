import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/crop.dart';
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
            child: const Text('বাতিল'),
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
        appBar: AppBar(title: const Text('ব্যবহারকারী')),
        body: Center(child: Text('ত্রুটি: $e')),
      ),
      data: (user) {
        if (user == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: const Text('ব্যবহারকারী')),
            body: const Center(child: Text('ব্যবহারকারী পাওয়া যায়নি')),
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
                title: 'মূল তথ্য',
                children: [
                  _KV(label: 'গ্রাম', value: user.village.isEmpty ? '—' : user.village),
                  _KV(label: 'ইউনিয়ন', value: user.union.isEmpty ? '—' : user.union),
                  _KV(label: 'তৈরি হয়েছে', value: formatDateBn(user.createdAt)),
                ],
              ),
              const SizedBox(height: 12),

              _SectionCard(
                title: 'পরিচয় ও আর্থিক',
                children: [
                  _KV(
                    label: 'এনআইডি নম্বর',
                    value: (user.nidNumber == null || user.nidNumber!.isEmpty)
                        ? '—'
                        : Bn.d(user.nidNumber),
                  ),
                  _KV(
                    label: 'এনআইডি যাচাই',
                    value: user.nidVerified ? 'যাচাইকৃত' : 'অযাচাইকৃত',
                    accent: user.nidVerified
                        ? AppColors.statusCompleted
                        : AppColors.statusDiscussion,
                  ),
                  _KV(
                    label: 'bKash',
                    value: (user.bkashNumber == null || user.bkashNumber!.isEmpty)
                        ? '—'
                        : Bn.d(user.bkashNumber),
                  ),
                  _KV(
                    label: 'Nagad',
                    value: (user.nagadNumber == null || user.nagadNumber!.isEmpty)
                        ? '—'
                        : Bn.d(user.nagadNumber),
                  ),
                  _KV(
                    label: 'ব্যাংক অ্যাকাউন্ট',
                    value: (user.bankAccount == null || user.bankAccount!.isEmpty)
                        ? '—'
                        : Bn.d(user.bankAccount),
                  ),
                  if (user.isFarmer)
                    _KV(
                      label: 'মোট জমি',
                      value: user.totalLandAcres == null
                          ? '—'
                          : Bn.acres(user.totalLandAcres!),
                    ),
                ],
              ),

              if (user.isBuyer) ...[
                const SizedBox(height: 12),
                _SectionCard(
                  title: 'ক্রেতা পরিসংখ্যান',
                  children: [
                    _KV(label: 'মোট অর্ডার', value: Bn.d(user.totalOrders)),
                    _KV(
                      label: 'রেটিং',
                      value: user.rating > 0
                          ? '${Bn.d(user.rating.toStringAsFixed(1))} / ৫'
                          : '—',
                    ),
                    _KV(
                      label: 'সফলতার হার',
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

              OutlinedButton.icon(
                icon: Icon(
                  user.blocked ? Icons.lock_open : Icons.block,
                ),
                label: Text(user.blocked ? 'আনব্লক করুন' : 'ব্লক করুন'),
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      user.blocked ? AppColors.accent : AppColors.error,
                  side: BorderSide(
                    color: user.blocked ? AppColors.accent : AppColors.error,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () async {
                  final blocking = !user.blocked;
                  final ok = await _confirm(
                    context,
                    title: blocking
                        ? 'ব্যবহারকারীকে ব্লক করবেন?'
                        : 'ব্যবহারকারীকে আনব্লক করবেন?',
                    message: blocking
                        ? 'ব্লক করলে এই ব্যবহারকারী অ্যাপ ব্যবহার করতে পারবেন না।'
                        : 'আনব্লক করলে এই ব্যবহারকারী আবার অ্যাপ ব্যবহার করতে পারবেন।',
                    confirmLabel: blocking ? 'ব্লক করুন' : 'আনব্লক করুন',
                    confirmColor:
                        blocking ? AppColors.error : AppColors.accent,
                  );
                  if (!ok) return;
                  await ref
                      .read(authRepositoryProvider)
                      .setBlocked(user.uid, blocking);
                  ref.invalidate(adminUserProvider(uid));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        blocking
                            ? 'ব্যবহারকারী ব্লক করা হয়েছে'
                            : 'ব্যবহারকারী আনব্লক করা হয়েছে',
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
      UserRole.farmer => 'কৃষক',
      UserRole.buyer => 'মধ্যস্থতাকারী / ক্রেতা',
      UserRole.admin => 'অ্যাডমিন',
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
                          horizontal: 10, vertical: 4),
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
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.statusRejectedBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'ব্লকড',
                          style: TextStyle(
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
                      const Icon(Icons.email_outlined,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          user.email!,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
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
                        const Icon(Icons.phone,
                            size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          Bn.d(user.phone),
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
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
    final mine = (cropsAsync.valueOrNull ?? const <Crop>[])
        .where((c) => c.farmerId == farmerId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recent = mine.take(5).toList();
    return _SectionCard(
      title: 'সাম্প্রতিক লিস্টিং',
      children: recent.isEmpty
          ? const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'কোনো লিস্টিং নেই',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            ]
          : [
              for (final c in recent)
                InkWell(
                  onTap: () => context.go('/admin/listings/${c.id}'),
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
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${Bn.kg(c.quantityKg)} • '
                                '${timeAgoBn(c.createdAt)}',
                                style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            color: AppColors.textSecondary),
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
    final mine = (ordersAsync.valueOrNull ?? const <PurchaseOrder>[])
        .where((o) => o.buyerId == buyerId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final recent = mine.take(5).toList();
    return _SectionCard(
      title: 'সাম্প্রতিক অর্ডার',
      children: recent.isEmpty
          ? const [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'কোনো অর্ডার নেই',
                  style: TextStyle(color: AppColors.textSecondary),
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
                                  fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${Bn.taka(o.totalAmount)} • '
                              '${timeAgoBn(o.createdAt)}',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12),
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
          'অপেক্ষমাণ',
          AppColors.statusPending,
          AppColors.statusPendingBg,
        ),
      OrderStatus.discussion => (
          'আলোচনা',
          AppColors.statusDiscussion,
          AppColors.statusDiscussionBg,
        ),
      OrderStatus.accepted => (
          'গৃহীত',
          AppColors.statusCompleted,
          AppColors.statusCompletedBg,
        ),
      OrderStatus.rejected => (
          'প্রত্যাখ্যাত',
          AppColors.error,
          AppColors.statusRejectedBg,
        ),
      OrderStatus.pickup => (
          'পিক-আপ',
          AppColors.statusPickup,
          AppColors.statusPickupBg,
        ),
      OrderStatus.transport => (
          'পরিবহনে',
          AppColors.statusTransport,
          AppColors.statusTransportBg,
        ),
      OrderStatus.completed => (
          'সম্পন্ন',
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
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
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
