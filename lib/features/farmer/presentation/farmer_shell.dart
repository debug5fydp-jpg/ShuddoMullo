import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/web_header.dart';

/// Bottom-nav shell for the farmer role: Home / Price / Orders / Profile.
/// Route segments match the four child tabs — go_router handles the state
/// preservation across switches.
class FarmerShell extends StatelessWidget {
  const FarmerShell({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  static List<({String route, IconData icon, IconData active, String label})>
      get _tabs => [
            (route: '/farmer', icon: Icons.home_outlined, active: Icons.home, label: S.tabHome),
            (route: '/farmer/price', icon: Icons.show_chart, active: Icons.show_chart, label: S.tabPrice),
            (route: '/farmer/orders', icon: Icons.shopping_cart_outlined, active: Icons.shopping_cart, label: S.tabOrders),
            (route: '/farmer/profile', icon: Icons.person_outline, active: Icons.person, label: S.tabProfile),
          ];

  int _currentIndex() {
    // Exact + prefix match. Longest-prefix first so /farmer/price beats /farmer.
    final ordered = List.generate(_tabs.length, (i) => i)
      ..sort((a, b) => _tabs[b].route.length.compareTo(_tabs[a].route.length));
    for (final i in ordered) {
      if (location == _tabs[i].route ||
          location.startsWith('${_tabs[i].route}/') ||
          location.startsWith('${_tabs[i].route}?')) {
        return i;
      }
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _currentIndex();
    final webHeader = isWebHeaderActive(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      // WebHeader is rendered globally by the top-level ShellRoute now,
      // so the shell only needs to surface its body. Bottom nav still
      // gets suppressed on web (handled below).
      body: child,
      // Hide the phone bottom nav whenever the WebHeader is taking
      // over — desktop users navigate from the inline tabs at the top.
      bottomNavigationBar: webHeader
          ? null
          : BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: (i) => context.go(_tabs[i].route),
              items: [
                for (var i = 0; i < _tabs.length; i++)
                  BottomNavigationBarItem(
                    icon: _NavIcon(
                      icon: i == currentIndex
                          ? _tabs[i].active
                          : _tabs[i].icon,
                      active: i == currentIndex,
                    ),
                    label: _tabs[i].label,
                  ),
              ],
            ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.icon, required this.active});
  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) {
    // Selected state adds a soft border like the mockup's "home" icon on
    // the farmer dashboard.
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: active
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.accent, width: 1.5),
            )
          : null,
      child: Icon(icon, size: 22),
    );
  }
}
