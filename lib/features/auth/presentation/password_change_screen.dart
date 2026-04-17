import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
        const SnackBar(content: Text('পাসওয়ার্ড পরিবর্তন হয়েছে')),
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
          return 'বর্তমান পাসওয়ার্ড সঠিক নয়।';
        case 'weak-password':
          return 'নতুন পাসওয়ার্ডটি খুব দুর্বল। অন্তত ৬ অক্ষরের দিন।';
        case 'google-account':
          return e.message ??
              'Google অ্যাকাউন্টের পাসওয়ার্ড পরিবর্তন করা যাবে না।';
        case 'requires-recent-login':
          return 'নিরাপত্তার কারণে আবার লগইন করে চেষ্টা করুন।';
        case 'too-many-requests':
          return 'একাধিক চেষ্টা করা হয়েছে। কিছুক্ষণ পর আবার চেষ্টা করুন।';
        case 'network-request-failed':
          return 'ইন্টারনেট সংযোগে সমস্যা হচ্ছে। সংযোগ দেখে আবার চেষ্টা করুন।';
        default:
          return e.message ?? 'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।';
      }
    }
    return 'কিছু একটা ভুল হয়েছে। আবার চেষ্টা করুন।';
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'পাসওয়ার্ড পরিবর্তন',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'নিরাপত্তার জন্য বর্তমান পাসওয়ার্ড দিয়ে নতুন পাসওয়ার্ড সেট করুন।',
              style: TextStyle(color: AppColors.textSecondary),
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
                labelText: 'বর্তমান পাসওয়ার্ড',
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
                labelText: 'নতুন পাসওয়ার্ড',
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
                labelText: 'নতুন পাসওয়ার্ড নিশ্চিত করুন',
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
                if (v != _next.text) return 'পাসওয়ার্ড মিলছে না';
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
                  : const Text('সংরক্ষণ করুন'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _submitting
                  ? null
                  : () {
                      if (context.canPop()) context.pop();
                    },
              child: const Text('বাতিল'),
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
