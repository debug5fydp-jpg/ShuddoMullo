import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_version.dart';
import '../constants/app_strings.dart';
import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import 'sign_out_confirm.dart';
import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';
import '../../features/auth/providers/auth_controller.dart';

/// Role-aware side drawer used across farmer, buyer, and admin shells.
/// Watches `currentUserProvider` and renders the right set of destinations
/// for the signed-in role. Dead-menu IconButtons across the app now open
/// this drawer instead of doing nothing.
class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final role = me?.role;

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            _Header(profile: me),
            const Divider(height: 1, color: AppColors.divider),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ..._itemsForRole(context, role),
                  const Divider(color: AppColors.divider),
                  // Language picker — works for every role, including
                  // signed-out users (drawer still reachable from some
                  // pre-auth screens). Bottom sheet shows bn + en in
                  // their native scripts so neither language is privileged.
                  ListTile(
                    leading: const Icon(
                      Icons.language,
                      color: AppColors.textPrimary,
                    ),
                    title: Text(
                      S.language,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(AppLocale.current.nativeName),
                    onTap: () {
                      // Capture the scaffold's navigator before popping
                      // the drawer so the bottom sheet shows against a
                      // context that's still attached once the drawer's
                      // ref has disposed.
                      final rootContext = Navigator.of(
                        context,
                        rootNavigator: true,
                      ).context;
                      Navigator.of(context).pop();
                      _showLanguageSheet(rootContext);
                    },
                  ),
                  const Divider(color: AppColors.divider),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.error),
                    title: Text(
                      S.signOut,
                      style: TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () async {
                      // Confirm BEFORE closing the drawer so the dialog
                      // uses a context that's guaranteed to still be
                      // mounted; root navigator keeps the dialog visible
                      // over the drawer.
                      final rootContext = Navigator.of(
                        context,
                        rootNavigator: true,
                      ).context;
                      final ok = await confirmSignOut(rootContext);
                      if (!ok) return;
                      if (context.mounted) Navigator.of(context).pop();
                      await ref.read(authControllerProvider.notifier).signOut();
                      if (rootContext.mounted) rootContext.go('/role');
                    },
                  ),
                ],
              ),
            ),
            // Version footer — always reflects the installed build,
            // read from AppVersion.current (seeded from pubspec.yaml via
            // package_info_plus at startup). Auto-updates after each
            // release because the release.sh bump + install refreshes
            // the installed APK's versionName.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Text(
                'v${AppVersion.current}',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context) {
    // Uses a Consumer so the sheet has its own ref/element independent of
    // the AppDrawer that opened it — that drawer is already unmounted by
    // the time the sheet's radio buttons fire, and its ref is disposed.
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final current = ref.watch(appLocaleProvider);
          return SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.language, color: AppColors.accent),
                      const SizedBox(width: 10),
                      Text(
                        S.chooseLanguage,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final locale in AppLocale.values)
                  RadioListTile<AppLocale>(
                    value: locale,
                    groupValue: current,
                    activeColor: AppColors.accent,
                    title: Text(
                      locale.nativeName,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onChanged: (value) async {
                      if (value == null) return;
                      await ref
                          .read(appLocaleProvider.notifier)
                          .setLocale(value);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  ),
                const SizedBox(height: 8),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _itemsForRole(BuildContext context, UserRole? role) {
    switch (role) {
      case UserRole.farmer:
        return [
          _DrawerItem(icon: Icons.home, label: S.tabHome, route: '/farmer'),
          _DrawerItem(
            icon: Icons.assignment_outlined,
            label: S.tabOrders,
            route: '/farmer/orders',
          ),
          _DrawerItem(
            icon: Icons.grass,
            label: tr('ফসল', 'Crops'),
            route: '/farmer/crops',
          ),
          _DrawerItem(
            icon: Icons.trending_up,
            label: tr('দর', 'Price'),
            route: '/farmer/price',
          ),
          _DrawerItem(
            icon: Icons.notifications_none,
            label: S.notifications,
            route: '/notifications',
          ),
          _DrawerItem(
            icon: Icons.support_agent,
            label: tr('হেল্প সাপোর্ট', 'Help Support'),
            route: '/support',
          ),
          _DrawerItem(
            icon: Icons.person_outline,
            label: S.tabProfile,
            route: '/farmer/profile',
          ),
          _DrawerItem(
            icon: Icons.show_chart,
            label: tr('আয়ের ইতিহাস', 'Income History'),
            route: '/income-history',
          ),
        ];
      case UserRole.buyer:
        return [
          _DrawerItem(icon: Icons.home, label: S.tabHome, route: '/buyer'),
          _DrawerItem(
            icon: Icons.assignment_outlined,
            label: S.tabOrders,
            route: '/buyer/orders',
          ),
          _DrawerItem(
            icon: Icons.storefront_outlined,
            label: tr('বাজার', 'Market'),
            route: '/buyer/marketplace',
          ),
          _DrawerItem(
            icon: Icons.notifications_none,
            label: S.notifications,
            route: '/notifications',
          ),
          _DrawerItem(
            icon: Icons.support_agent,
            label: tr('হেল্প সাপোর্ট', 'Help Support'),
            route: '/support',
          ),
          _DrawerItem(
            icon: Icons.person_outline,
            label: S.tabProfile,
            route: '/buyer/profile',
          ),
          _DrawerItem(
            icon: Icons.show_chart,
            label: tr('আয়ের ইতিহাস', 'Income History'),
            route: '/income-history',
          ),
        ];
      case UserRole.admin:
        return [
          _DrawerItem(
            icon: Icons.dashboard_outlined,
            label: tr('ড্যাশবোর্ড', 'Dashboard'),
            route: '/admin',
          ),
          _DrawerItem(
            icon: Icons.people_alt_outlined,
            label: tr('ইউজার', 'Users'),
            route: '/admin/users',
          ),
          _DrawerItem(
            icon: Icons.list_alt_outlined,
            label: tr('লিস্টিং', 'Listings'),
            route: '/admin/listings',
          ),
          _DrawerItem(
            icon: Icons.receipt_long_outlined,
            label: tr('ট্রানজ্যাকশন', 'Transactions'),
            route: '/admin/transactions',
          ),
          _DrawerItem(
            icon: Icons.notifications_none,
            label: S.notifications,
            route: '/notifications',
          ),
          _DrawerItem(
            icon: Icons.support_agent,
            label: tr('হেল্প সাপোর্ট', 'Help Support'),
            route: '/admin/support',
          ),
        ];
      case null:
        return const [];
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.profile});
  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final name = profile?.name ?? '';
    final roleLabel = switch (profile?.role) {
      UserRole.farmer => S.roleFarmer,
      UserRole.buyer => S.roleBuyer,
      UserRole.admin => S.roleAdmin,
      null => '',
    };
    final photoUrl = profile?.profilePhotoUrl;
    final initial = name.isNotEmpty ? name.characters.first.toUpperCase() : '?';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: const BoxDecoration(color: AppColors.primary),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.15),
            backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
                ? NetworkImage(photoUrl)
                : null,
            child: (photoUrl == null || photoUrl.isEmpty)
                ? Text(
                    initial,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? S.appName : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (roleLabel.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    roleLabel,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.textPrimary),
      title: Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () {
        // Close the drawer before routing so the back animation doesn't
        // interrupt go_router's navigation.
        Navigator.of(context).pop();
        context.go(route);
      },
    );
  }
}
