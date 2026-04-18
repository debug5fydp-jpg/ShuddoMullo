import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Global back-button interceptor. Mounted once at the top of the router
/// tree (inside a shell route) so every screen gets the same behaviour:
///
/// * On drill-down screens → `canPop: true`, so the nested Navigator pops
///   naturally (which is what the user wants: back → previous screen).
/// * On app-root screens (home dashboards, tab targets, auth roots)
///   → `canPop: false` and we prompt to confirm exit.
///
/// Earlier revisions used `GoRouter.canPop()` to decide, but with nested
/// ShellRoutes that value doesn't reliably reflect pushed detail screens,
/// so every back press was falling through to the exit dialog. Driving
/// the decision off the matched location is far more predictable.
class ExitScope extends StatelessWidget {
  const ExitScope({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  static const _rootLocations = {
    '/splash',
    '/role',
    '/complete-profile',
    '/farmer',
    '/farmer/price',
    '/farmer/orders',
    '/farmer/profile',
    '/buyer',
    '/buyer/orders',
    '/buyer/trips',
    '/buyer/market',
    '/buyer/profile',
    '/admin',
  };

  bool get _isRoot => _rootLocations.contains(location);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isRoot,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final confirm = await _askExit(context);
        if (confirm == true) {
          await SystemNavigator.pop();
        }
      },
      child: child,
    );
  }

  Future<bool?> _askExit(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        title: Text(tr('অ্যাপ বন্ধ করবেন?', 'Close the app?')),
        content: Text(tr(
          'আপনি কি অ্যাপটি বন্ধ করতে চান?',
          'Do you want to close the app?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(tr('না', 'No')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(tr('হ্যাঁ, বন্ধ করুন', 'Yes, close')),
          ),
        ],
      ),
    );
  }
}
