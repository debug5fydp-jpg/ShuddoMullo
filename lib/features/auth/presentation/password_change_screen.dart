import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../providers/auth_controller.dart';

/// In-app password change for email/password users. Reauthentication is
/// done by the repository; failures surface as Bangla messages in an
/// inline red panel (same pattern as [ForgotPasswordScreen]) so users
/// don't lose the form values to a fleeting snackbar.
class PasswordChangeScreen extends ConsumerStatefulWidget {
  const PasswordChangeScreen({super.key});

  @override
  ConsumerState<PasswordChangeScreen> createState() =>
      _PasswordChangeScreenState();
}

class _PasswordChangeScreenState extends ConsumerState<PasswordChangeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNext = true;
  bool _obscureConfirm = true;

  bool _submitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('পাসওয়ার্ড পরিবর্তন হয়েছে', 'Password changed'))),
      );
      if (context.canPop()) context.pop();
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _messageFor(e);
        _submitting = false;
      });
    }
  }

  String _messageFor(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          return tr('বর্তমান পাসওয়ার্ড সঠিক নয়।', 'The current password is incorrect.');
        case 'weak-password':
          return tr('নতুন পাসওয়ার্ডটি খুব দুর্বল। অন্তত ৬ অক্ষরের দিন।',
              'The new password is too weak. Use at least 6 characters.');
        case 'google-account':
          return e.message ??
              tr('Google অ্যাকাউন্টের পাসওয়ার্ড পরিবর্তন করা যাবে না।',
                  "Cannot change password for a Google account.");
        case 'requires-recent-login':
          return tr('নিরাপত্তার কারণে আবার লগইন করে চেষ্টা করুন।',
              'For security, please log in again and try.');
        case 'too-many-requests':
          return tr('একাধিক চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।',
              'Too many attempts. Please try again in a moment.');
        case 'network-request-failed':
          return tr('ইন্টারনেট সংযোগে সমস্যা হচ্ছে। সংযোগ দেখে আবার চেষ্টা করুন।',
              'Internet connection problem. Check your connection and try again.');
        default:
          return e.message ??
              tr('কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।',
                  'Something went wrong. Please try again.');
      }
    }
    return tr('কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।',
        'Something went wrong. Please try again.');
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: tr('পাসওয়ার্ড পরিবর্তন', 'Change password'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                'নিরাপত্তার জন্য বর্তমান পাসওয়ার্ড দিয়ে নতুন পাসওয়ার্ড সেট করুন।',
                'For security, set a new password using your current password.',
              ),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 20),
            if (_errorMessage != null) ...[
              _ErrorPanel(message: _errorMessage!),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _current,
              obscureText: _obscureCurrent,
              decoration: InputDecoration(
                labelText: tr('বর্তমান পাসওয়ার্ড', 'Current password'),
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscureCurrent
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                ),
              ),
              validator: V.password,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _next,
              obscureText: _obscureNext,
              decoration: InputDecoration(
                labelText: tr('নতুন পাসওয়ার্ড', 'New password'),
                prefixIcon: const Icon(Icons.lock_reset),
                suffixIcon: IconButton(
                  icon: Icon(_obscureNext
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => _obscureNext = !_obscureNext),
                ),
              ),
              validator: V.password,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirm,
              obscureText: _obscureConfirm,
              decoration: InputDecoration(
                labelText: tr('নতুন পাসওয়ার্ড নিশ্চিত করুন',
                    'Confirm new password'),
                prefixIcon: const Icon(Icons.lock_reset),
                suffixIcon: IconButton(
                  icon: Icon(_obscureConfirm
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
              validator: (v) {
                final base = V.password(v);
                if (base != null) return base;
                if (v != _next.text) {
                  return tr('পাসওয়ার্ড মিলছে না', "Passwords don't match");
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(tr('সংরক্ষণ করুন', 'Save')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _submitting
                  ? null
                  : () {
                      if (context.canPop()) context.pop();
                    },
              child: Text(tr('বাতিল', 'Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Red inline error shown above the form when the password change fails
/// — mirrors [ForgotPasswordScreen]'s pattern so failure UX stays
/// consistent across auth screens.
class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.statusRejectedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
