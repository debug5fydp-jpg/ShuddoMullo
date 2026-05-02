import 'package:flutter/material.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Shows a confirm/cancel dialog before signing the user out.
/// Returns `true` when the user confirms, `false` on cancel/dismiss.
/// Shared across every logout entry point (drawer, admin dashboard,
/// farmer/buyer profile buttons) so the wording stays consistent and
/// accidental single-tap sign-outs are impossible.
Future<bool> confirmSignOut(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      title: Text(tr('সাইন আউট করবেন?', 'Sign out?')),
      content: Text(tr(
        'আপনাকে আবার সাইন ইন করতে হবে।',
        'You will need to sign in again.',
      )),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(tr('না', 'No')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          child: Text(tr('হ্যাঁ, সাইন আউট', 'Yes, sign out')),
        ),
      ],
    ),
  );
  return result == true;
}
