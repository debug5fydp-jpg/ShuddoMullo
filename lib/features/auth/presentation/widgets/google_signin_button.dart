import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_locale.dart';
import '../../../../core/theme/app_colors.dart';
import '../../providers/auth_controller.dart';

/// Shared "Continue with Google" button for the login + role-select
/// screens. Handles the sign-in flow directly and routes the user:
///   * existing profile → router redirect takes them to their shell
///   * first-time Google user → `/complete-profile`
///   * cancel / error → snackbar
class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({super.key, this.label = 'Continue with Google'});

  final String label;

  @override
  ConsumerState<GoogleSignInButton> createState() =>
      _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      final profile = await ref
          .read(authControllerProvider.notifier)
          .signInWithGoogle();
      if (!mounted) return;
      if (profile == null) {
        // First-time Google user — complete-profile screen will finish the
        // onboarding and the router redirect handles navigation.
        context.go('/complete-profile');
      }
    } on Object catch (e) {
      if (!mounted) return;
      // Suppress the user-cancelled case silently — they just backed out.
      final msg = e.toString();
      if (!msg.contains('cancelled')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Google লগইন ব্যর্থ: $msg', 'Google sign-in failed: $msg'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: _busy ? null : _run,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(vertical: 14),
          backgroundColor: Colors.white,
        ),
        child: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Inline SVG-equivalent Google "G" — drawn with a stacked
                  // icon so we don't need to ship an SVG asset. Tinted to
                  // match Google's brand multicolour logo roughly.
                  const _GoogleMark(),
                  const SizedBox(width: 10),
                  Text(
                    widget.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Canonical Google "G" mark — pulled from Google's official brand
/// assets (developers.google.com/identity/images/g-logo.png) and bundled
/// as assets/images/google_g.png. Rendering the real 4-colour arc logo
/// matches what users recognise from every other Google-auth screen,
/// instead of the earlier sweep-gradient approximation.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/google_g.png',
      width: 20,
      height: 20,
      fit: BoxFit.contain,
    );
  }
}
