import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';
import '../constants/app_strings.dart';
import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'language_menu.dart';
import 'notification_bell.dart';
import 'sign_out_confirm.dart';
import '../../features/auth/providers/auth_controller.dart';

/// Sticky horizontal header used on desktop web in place of the
/// dark-green AppBar + bottom nav combo. Logo on the left, role-aware
/// navigation links inline, notification bell + profile menu on the
/// right. Native + narrow screens get [SizedBox.shrink] back so the
/// existing mobile chrome (AppBar / BottomNav / hamburger) stays.
///
/// `currentRoute` is the matchedLocation from go_router so the active
/// link can be highlighted. The shells pass it down explicitly because
/// the header sits ABOVE the route's nested navigator.
class WebHeader extends ConsumerWidget {
  const WebHeader({super.key, required this.currentRoute, this.minWidth = 900});

  final String currentRoute;
  final double minWidth;

  bool _shouldShow(BuildContext context) {
    if (!kIsWeb) return false;
    return MediaQuery.sizeOf(context).width >= minWidth;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_shouldShow(context)) return const SizedBox.shrink();

    final me = ref.watch(currentUserProvider).valueOrNull;
    final tabs = _tabsForRole(me?.role);

    // Header background spans the full viewport, but the inner row
    // (logo + tabs + profile) is constrained to the same 1400-px
    // column with the same per-width padding as the body, so the logo
    // visually lines up with the start of every screen's content.
    final width = MediaQuery.sizeOf(context).width;
    final pad = width >= 1600
        ? 240.0
        : width >= 1200
        ? 160.0
        : width >= 900
        ? 120.0
        : 80.0;

    // Material wrapper is required because PopupMenuButton + InkWells
    // inside the profile dropdown look up a Material ancestor for their
    // splash inks. The WebHeader sits at the top of the shell — outside
    // any Scaffold's body — so no Material is implicitly above it
    // otherwise.
    return Material(
      color: AppColors.surface,
      elevation: 0,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        padding: EdgeInsets.symmetric(horizontal: pad, vertical: 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Logo + wordmark
                GestureDetector(
                  onTap: () => context.go(_homeFor(me?.role)),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.accentBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.eco,
                            color: AppColors.accent,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          S.appName,
                          style: AppType.display(
                            size: 22,
                            weight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 40),
                // Inline tabs
                for (final tab in tabs) ...[
                  _HeaderTab(
                    label: tab.label,
                    icon: tab.icon,
                    active: _isActive(currentRoute, tab.route),
                    onTap: () => context.go(tab.route),
                  ),
                  const SizedBox(width: 8),
                ],
                const Spacer(),
                // Right cluster: language toggle + bell + profile menu
                const LanguageMenu(),
                const SizedBox(width: 8),
                const NotificationBell(),
                const SizedBox(width: 8),
                _ProfileMenu(profile: me),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _isActive(String current, String route) {
    if (current == route) return true;
    // Special-case shell roots so Home doesn't swallow every sub-route
    // (e.g. `/farmer/price` should highlight Price, not Home).
    if (route == '/farmer') {
      return current.startsWith('/farmer/order/');
    }
    if (route == '/buyer') {
      return current.startsWith('/buyer/order/');
    }
    if (route == '/admin') {
      return false;
    }

    // Default: treat sub-routes as part of their parent tab.
    return current.startsWith('$route/');
  }

  String _homeFor(UserRole? role) {
    return switch (role) {
      UserRole.farmer => '/farmer',
      UserRole.buyer => '/buyer',
      UserRole.admin => '/admin',
      null => '/',
    };
  }

  List<_Tab> _tabsForRole(UserRole? role) {
    // Profile tab is intentionally absent — the avatar dropdown in
    // the right cluster already opens the profile screen, so a
    // separate inline tab is redundant on web.
    switch (role) {
      case UserRole.farmer:
        return [
          _Tab(S.tabHome, Icons.home_outlined, '/farmer'),
          _Tab(tr('ফসল', 'Crops'), Icons.grass, '/farmer/crops'),
          _Tab(S.tabPrice, Icons.show_chart, '/farmer/price'),
          _Tab(S.tabOrders, Icons.assignment_outlined, '/farmer/orders'),
          _Tab(tr('সাপোর্ট', 'Support'), Icons.support_agent, '/support'),
        ];
      case UserRole.buyer:
        return [
          _Tab(S.tabHome, Icons.home_outlined, '/buyer'),
          _Tab(S.tabOrders, Icons.assignment_outlined, '/buyer/orders'),
          _Tab(tr('বাজার', 'Market'), Icons.show_chart, '/buyer/market'),
          _Tab(
            tr('মার্কেটপ্লেস', 'Marketplace'),
            Icons.storefront_outlined,
            '/buyer/marketplace',
          ),
          _Tab(tr('সাপোর্ট', 'Support'), Icons.support_agent, '/support'),
        ];
      case UserRole.admin:
        return [
          _Tab(
            tr('ড্যাশবোর্ড', 'Dashboard'),
            Icons.dashboard_outlined,
            '/admin',
          ),
          _Tab(tr('ইউজার', 'Users'), Icons.people_alt_outlined, '/admin/users'),
          _Tab(
            tr('লিস্টিং', 'Listings'),
            Icons.list_alt_outlined,
            '/admin/listings',
          ),
          _Tab(
            tr('লেনদেন', 'Transactions'),
            Icons.receipt_long_outlined,
            '/admin/transactions',
          ),
          _Tab(tr('সাপোর্ট', 'Support'), Icons.support_agent, '/admin/support'),
        ];
      case null:
        return const [];
    }
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.route);
  final String label;
  final IconData icon;
  final String route;
}

class _HeaderTab extends StatefulWidget {
  const _HeaderTab({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_HeaderTab> createState() => _HeaderTabState();
}

class _HeaderTabState extends State<_HeaderTab> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.active
        ? AppColors.accent
        : (_hover ? AppColors.accent : AppColors.textPrimary);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: widget.active ? AppColors.accentBg : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 16, color: base),
              const SizedBox(width: 6),
              Text(
                widget.label,
                style: TextStyle(
                  color: base,
                  fontWeight: widget.active ? FontWeight.w800 : FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenu extends ConsumerWidget {
  const _ProfileMenu({required this.profile});
  final UserProfile? profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final initial = (profile?.name.isNotEmpty ?? false)
        ? profile!.name.characters.first.toUpperCase()
        : '?';
    return PopupMenuButton<String>(
      tooltip: profile?.name ?? '',
      offset: const Offset(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: '_header',
          enabled: false,
          height: 56,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile?.name ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              if ((profile?.email ?? '').isNotEmpty)
                Text(
                  profile!.email!,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 18,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 10),
              Text(S.tabProfile),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              const Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: 10),
              Text(tr('প্রোফাইল সম্পাদনা', 'Edit profile')),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'signout',
          child: Row(
            children: [
              const Icon(Icons.logout, size: 18, color: AppColors.error),
              const SizedBox(width: 10),
              Text(S.signOut, style: const TextStyle(color: AppColors.error)),
            ],
          ),
        ),
      ],
      onSelected: (value) async {
        if (value == 'profile') {
          final route = switch (profile?.role) {
            UserRole.farmer => '/farmer/profile',
            UserRole.buyer => '/buyer/profile',
            UserRole.admin => '/admin',
            null => '/',
          };
          context.go(route);
        } else if (value == 'edit') {
          context.push('/edit-profile');
        } else if (value == 'signout') {
          // Defer one microtask so the popup has fully unmounted
          // before we open the confirm dialog — without this the
          // dialog can fail to surface on web and the whole flow
          // appears as a no-op tap.
          await Future<void>.delayed(Duration.zero);
          if (!context.mounted) return;
          final confirmed = await confirmSignOut(context);
          if (!confirmed) return;
          try {
            await ref.read(authControllerProvider.notifier).signOut();
          } on Object catch (e) {
            debugPrint('[web_header] signOut failed: $e');
          }
          // Router's auth redirect handles the navigation when the
          // user goes signedIn → null, so context.go is just a
          // belt-and-braces nudge.
          if (context.mounted) context.go('/');
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.accent,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// True when the current screen should hide its mobile chrome (AppBar /
/// BottomNav) because the WebHeader is showing above it. Use this in
/// shells + screens that need to suppress duplicate navigation.
bool isWebHeaderActive(BuildContext context, {double minWidth = 900}) {
  return kIsWeb && MediaQuery.sizeOf(context).width >= minWidth;
}
