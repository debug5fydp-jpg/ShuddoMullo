import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/constants/app_strings.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';
import '../../auth/providers/auth_controller.dart';

/// Lightweight admin dashboard: four analytics tiles (total farmers,
/// buyers, orders, crops) + quick links to the management screens.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(_usersStream);
    final ordersAsync = ref.watch(_ordersStream);
    final cropsAsync = ref.watch(_cropsStream);

    final users = usersAsync.valueOrNull ?? const <UserProfile>[];
    final farmers = users.where((u) => u.role == UserRole.farmer).length;
    final buyers = users.where((u) => u.role == UserRole.buyer).length;
    final orders = ordersAsync.valueOrNull ?? const [];
    final crops = cropsAsync.valueOrNull ?? const [];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(S.adminDashboard),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).signOut();
              if (context.mounted) context.go('/role');
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            S.analytics,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.grass,
                  iconColor: AppColors.accent,
                  bg: AppColors.accentBg,
                  value: Bn.d(farmers),
                  label: S.totalFarmers,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  icon: Icons.local_shipping,
                  iconColor: AppColors.statOrange,
                  bg: AppColors.statOrangeBg,
                  value: Bn.d(buyers),
                  label: S.totalBuyers,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.assignment,
                  iconColor: AppColors.statBlue,
                  bg: AppColors.statBlueBg,
                  value: Bn.d(orders.length),
                  label: S.totalOrders,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  icon: Icons.eco,
                  iconColor: AppColors.statPurple,
                  bg: AppColors.statPurpleBg,
                  value: Bn.d(crops.length),
                  label: S.totalCrops,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'পরিচালনা',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          _Link(
            icon: Icons.people_outline,
            label: S.allUsers,
            onTap: () => context.go('/admin/users'),
          ),
          _Link(
            icon: Icons.storefront_outlined,
            label: S.allListings,
            onTap: () => context.go('/admin/listings'),
          ),
          _Link(
            icon: Icons.receipt_long_outlined,
            label: S.transactions,
            onTap: () => context.go('/admin/transactions'),
          ),
        ],
      ),
    );
  }
}

// Private providers just for the admin dashboard — prevent accidental use
// from farmer/buyer screens that shouldn't see the full dataset.
final _usersStream = StreamProvider.autoDispose(
  (ref) => ref.watch(userRepositoryProvider).watchAll(),
);
final _ordersStream = StreamProvider.autoDispose(
  (ref) => ref.watch(orderRepositoryProvider).watchAll(),
);
final _cropsStream = StreamProvider.autoDispose(
  (ref) => ref.watch(cropRepositoryProvider).watchMarketplace(limit: 200),
);

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.bg,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final Color bg;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.0,
            ),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _Link extends StatelessWidget {
  const _Link({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
