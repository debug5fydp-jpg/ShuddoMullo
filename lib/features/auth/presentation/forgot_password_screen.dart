import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../providers/auth_controller.dart';

/// Two-step password reset UX: user submits their email, then sees a
/// success panel confirming the link was sent with a 30s-cooldown
/// "resend" and a back-to-login button. Errors render inline instead of
/// as a snackbar so users can fix them without losing context.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  static const _resendSeconds = 30;

  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();

  bool _sent = false;
  bool _submitting = false;
  String? _errorMessage;
  String _sentToEmail = '';

  Timer? _resendTimer;
  int _resendRemaining = 0;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startResendCountdown() {
    _resendTimer?.cancel();
    setState(() => _resendRemaining = _resendSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendRemaining <= 1) {
        timer.cancel();
        setState(() => _resendRemaining = 0);
      } else {
        setState(() => _resendRemaining -= 1);
      }
    });
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    final email = _email.text.trim();
    try {
      await ref
          .read(authControllerProvider.notifier)
          .sendPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _sent = true;
        _sentToEmail = email;
        _submitting = false;
      });
      _startResendCountdown();
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _messageFor(e);
        _submitting = false;
      });
    }
  }

  Future<void> _resend() async {
    if (_resendRemaining > 0 || _submitting) return;
    setState(() => _submitting = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .sendPasswordReset(_sentToEmail);
      if (!mounted) return;
      setState(() => _submitting = false);
      _startResendCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('রিসেট লিংক আবার পাঠানো হয়েছে', 'Reset link sent again')),
          duration: const Duration(seconds: 3),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        // Fall back to error panel by returning to the form state so the
        // user can correct the email if Firebase now rejects it.
        _sent = false;
        _errorMessage = _messageFor(e);
      });
    }
  }

  /// Translates a Firebase auth error code into a Bangla sentence the
  /// farmer can act on. Falls back to a generic message for unknown
  /// codes / non-Firebase exceptions.
  String _messageFor(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-email':
          return tr('ইমেইল ঠিকানাটি সঠিক নয়।', 'The email address is not valid.');
        case 'user-not-found':
          return tr('এই ইমেইলের সাথে কোনো একাউন্ট পাওয়া যায়নি।',
              'No account was found with this email.');
        case 'missing-email':
          return tr('দয়া করে ইমেইল ঠিকানা দিন।', 'Please enter an email address.');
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
      title: tr('পাসওয়ার্ড রিসেট', 'Password reset'),
      child: _sent ? _buildSuccessPanel() : _buildForm(),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr(
              'আপনার একাউন্টের ইমেইল দিন, আমরা পাসওয়ার্ড রিসেট লিংক পাঠিয়ে দেব।',
              "Enter your account's email and we'll send you a password reset link.",
            ),
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          if (_errorMessage != null) ...[
            _ErrorPanel(message: _errorMessage!),
            const SizedBox(height: 14),
          ],
          TextFormField(
            controller: _email,
            decoration: InputDecoration(
              labelText: tr('ইমেইল', 'Email'),
              prefixIcon: const Icon(Icons.email_outlined),
            ),
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: V.email,
            onFieldSubmitted: (_) => _submitting ? null : _send(),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _submitting ? null : _send,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(tr('রিসেট লিংক পাঠান', 'Send reset link')),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => context.push('/login'),
            child: Text(tr('লগইনে ফিরে যান', 'Back to login')),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessPanel() {
    final canResend = _resendRemaining == 0 && !_submitting;
    final resendLabel = _resendRemaining > 0
        ? tr('আবার পাঠান ($_resendRemaining সে.)',
            'Resend ($_resendRemaining s)')
        : tr('আবার পাঠান', 'Resend');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: AppColors.accentBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline,
              color: AppColors.accent,
              size: 48,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            tr('ইমেইল পাঠানো হয়েছে', 'Email sent'),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.accentBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                  children: [
                    TextSpan(
                        text: tr('পাসওয়ার্ড রিসেট লিংক পাঠানো হয়েছে ',
                            'Password reset link sent to ')),
                    TextSpan(
                      text: _sentToEmail,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    TextSpan(text: tr(' ঠিকানায়।', '.')),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  'আপনার ইনবক্স দেখুন — না পেলে স্প্যাম / জাঙ্ক ফোল্ডারটিও চেক করুন।',
                  "Check your inbox — if you can't find it, also check your spam / junk folder.",
                ),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: canResend ? _resend : null,
          icon: _submitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                )
              : const Icon(Icons.refresh, color: AppColors.accent),
          label: Text(
            resendLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.accent,
            side: BorderSide(
              color: canResend
                  ? AppColors.accent
                  : AppColors.border,
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: () => context.push('/login'),
          icon: const Icon(Icons.arrow_back),
          label: Text(tr('লগইনে ফিরে যান', 'Back to login')),
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: () {
              setState(() {
                _sent = false;
                _errorMessage = null;
              });
              _resendTimer?.cancel();
            },
            child: Text(tr('অন্য ইমেইল ব্যবহার করুন', 'Use a different email')),
          ),
        ),
      ],
    );
  }
}

/// Red inline error shown above the email field when
/// `sendPasswordReset` fails — keeps the farmer in context instead of a
/// transient snackbar.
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
