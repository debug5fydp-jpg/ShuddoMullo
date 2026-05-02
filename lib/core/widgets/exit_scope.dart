import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user_profile.dart';
import '../../data/services/providers.dart';
import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Global back-button interceptor. Mounted once at the top of the router
/// tree (inside the outermost shell route) so every screen gets the same
/// behaviour:
///
/// 1. If go_router has history to pop → pop to the previous screen.
/// 2. Otherwise, if we're on a drill-down screen with no history (reached
///    via a redirect that reset the stack) → go to the role's home so the
///    user never drops out of the app unexpectedly.
/// 3. Only at an actual app-root location → prompt to confirm exit.
class ExitScope extends ConsumerWidget {
  const ExitScope({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  // Only true "home" screens show the exit dialog. Non-home bottom-nav
  // tabs (/farmer/price, /buyer/orders, etc.) fall through to the "no
  // history → role home" branch below so their first back press returns
  // the user to the home tab, matching standard Android behaviour.
  static const _rootLocations = {
    '/',
    '/splash',
    '/role',
    '/complete-profile',
    '/farmer',
    '/buyer',
    '/admin',
  };

  bool get _isRoot => _rootLocations.contains(location);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final router = GoRouter.of(context);
        if (router.canPop()) {
          router.pop();
          return;
        }
        if (!_isRoot) {
          // No router history but we're not at a root either — redirect to
          // the signed-in user's home instead of letting Flutter close the
          // app. Falls back to `/role` when the profile hasn't loaded.
          final me = ref.read(currentUserProvider).valueOrNull;
          final home = switch (me?.role) {
            UserRole.farmer => '/farmer',
            UserRole.buyer => '/buyer',
            UserRole.admin => '/admin',
            null => '/role',
          };
          if (context.mounted) context.go(home);
          return;
        }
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
