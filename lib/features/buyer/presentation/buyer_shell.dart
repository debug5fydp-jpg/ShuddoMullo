import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/web_header.dart';

/// Four-tab bottom-nav shell for the buyer role. Home / Orders / Market /
/// Profile. "Trips" used to live here as a standalone planning feature
/// but trip control now rides on the order lifecycle (farmer-owned), so
/// the tab was removed alongside the trip planning screens.
class BuyerShell extends StatelessWidget {
  const BuyerShell({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  static List<({String route, IconData icon, IconData active, String label})>
      get _tabs => [
            (route: '/buyer', icon: Icons.home_outlined, active: Icons.home, label: S.tabHome),
            (route: '/buyer/orders', icon: Icons.assignment_outlined, active: Icons.assignment, label: S.tabOrders),
            (route: '/buyer/market', icon: Icons.show_chart, active: Icons.show_chart, label: S.tabMarket),
            (route: '/buyer/profile', icon: Icons.person_outline, active: Icons.person, label: S.tabProfile),
          ];

  int _currentIndex() {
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
      drawer: webHeader
          ? null
          : Drawer(
              child: SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      ListTile(
                        leading: Icon(
                          i == currentIndex
                              ? _tabs[i].active
                              : _tabs[i].icon,
                          color: AppColors.accent,
                        ),
                        title: Text(_tabs[i].label),
                        selected: i == currentIndex,
                        selectedTileColor: AppColors.accentBg,
                        onTap: () {
                          Navigator.pop(context);
                          context.go(_tabs[i].route);
                        },
                      ),
                  ],
                ),
              ),
            ),
      // WebHeader is rendered globally by the top-level ShellRoute now,
      // so the shell only needs to surface its body. Bottom nav still
      // gets suppressed on web (handled below).
      body: child,
      bottomNavigationBar: webHeader
          ? null
          : BottomNavigationBar(
              currentIndex: currentIndex,
              onTap: (i) => context.go(_tabs[i].route),
              items: [
                for (var i = 0; i < _tabs.length; i++)
                  BottomNavigationBarItem(
                    icon: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: i == currentIndex
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: AppColors.accent, width: 1.5),
                            )
                          : null,
                      child: Icon(
                        i == currentIndex
                            ? _tabs[i].active
                            : _tabs[i].icon,
                        size: 22,
                      ),
                    ),
                    label: _tabs[i].label,
                  ),
              ],
            ),
    );
  }
}
