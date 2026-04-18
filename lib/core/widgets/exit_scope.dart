import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Global back-button interceptor. Mounted once at the top of the router
/// tree (inside a shell route) so every screen gets the same behaviour:
/// * if the router has history to pop → pop normally
/// * otherwise → show a Bangla exit-confirmation dialog; `SystemNavigator.pop`
///   closes the app only after explicit confirmation.
///
/// Lives here (not as a StatefulWidget) because there's no per-screen state
/// to keep; PopScope reads the go_router instance via the build context
/// each time back is pressed.
class ExitScope extends StatelessWidget {
  const ExitScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final router = GoRouter.of(context);
        // History inside the router (e.g. a pushed detail screen) pops
        // normally. Only bail to the exit dialog when we're truly at a
        // root entry point.
        if (router.canPop()) {
          router.pop();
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
