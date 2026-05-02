import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/editable_avatar.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';
import '../providers/auth_controller.dart';

/// Shared edit-profile screen used by both farmers and buyers. Prefills the
/// form from `currentUserProvider`, then writes the updated profile via
/// [AuthRepository.updateProfile] which does a merge-set on
/// `users/{uid}`. Farmer-only fields (মোট জমি) are shown conditionally based
/// on [UserProfile.role].
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _village = TextEditingController();
  final _union = TextEditingController();
  final _nid = TextEditingController();
  final _totalLand = TextEditingController();
  final _bkash = TextEditingController();
  final _nagad = TextEditingController();
  final _bank = TextEditingController();

  String? _uploadedPhotoUrl;
  bool _prefilled = false;
  bool _saving = false;
  bool _sendingVerification = false;
  bool _checkingVerification = false;
  // Cached so we can flip the banner to "verified" without waiting for a
  // full Firebase rebuild after the user taps "check".
  bool? _emailVerifiedOverride;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _village.dispose();
    _union.dispose();
    _nid.dispose();
    _totalLand.dispose();
    _bkash.dispose();
    _nagad.dispose();
    _bank.dispose();
    super.dispose();
  }

  void _prefill(UserProfile me) {
    if (_prefilled) return;
    _prefilled = true;
    // Server stores numeric fields as Latin digits — convert to the
    // active locale's script when prefilling so the visible value
    // matches what the user would type.
    String numLocalised(String s) =>
        AppLocale.current == AppLocale.bn ? Bn.d(s) : s;
    _name.text = me.name;
    _phone.text = numLocalised(me.phone);
    _village.text = me.village;
    _union.text = me.union;
    _nid.text = numLocalised(me.nidNumber ?? '');
    _totalLand.text = me.totalLandAcres != null
        ? numLocalised(me.totalLandAcres!.toString())
        : '';
    _bkash.text = numLocalised(me.bkashNumber ?? '');
    _nagad.text = numLocalised(me.nagadNumber ?? '');
    _bank.text = numLocalised(me.bankAccount ?? '');
    _uploadedPhotoUrl = me.profilePhotoUrl;
  }

  Future<void> _submit(UserProfile me) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      // Persist phone / NID / payment numbers in Latin script so server
      // queries + payment integrations stay locale-agnostic. The visible
      // input may have been Bangla digits while the user typed.
      final phoneLatin = Bn.toLatin(_phone.text).trim();
      final nidLatin = Bn.toLatin(_nid.text).trim();
      final bkashLatin = Bn.toLatin(_bkash.text).trim();
      final nagadLatin = Bn.toLatin(_nagad.text).trim();
      final bankLatin = Bn.toLatin(_bank.text).trim();
      final updated = me.copyWith(
        name: _name.text.trim(),
        phone: phoneLatin,
        village: _village.text.trim(),
        union: _union.text.trim(),
        nidNumber: nidLatin.isEmpty ? null : nidLatin,
        totalLandAcres: me.isFarmer
            ? Bn.parseDouble(_totalLand.text)
            : me.totalLandAcres,
        bkashNumber: bkashLatin.isEmpty ? null : bkashLatin,
        nagadNumber: nagadLatin.isEmpty ? null : nagadLatin,
        bankAccount: bankLatin.isEmpty ? null : bankLatin,
        profilePhotoUrl: _uploadedPhotoUrl,
      );
      await ref.read(authRepositoryProvider).updateProfile(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('প্রোফাইল আপডেট হয়েছে', 'Profile updated'))),
      );
      if (context.canPop()) context.pop();
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(currentUserProvider);
    final me = async.valueOrNull;
    if (me == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    _prefill(me);

    return AppScaffold(
      title: tr('প্রোফাইল ${S.edit}', '${S.edit} Profile'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  EditableAvatar(
                    uid: me.uid,
                    photoUrl: _uploadedPhotoUrl,
                    radius: 28,
                    persist: true,
                    placeholderColor: AppColors.accent,
                    onUploaded: (url) =>
                        setState(() => _uploadedPhotoUrl = url),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          me.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          me.isFarmer ? S.roleFarmer : S.roleBuyer,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildEmailVerificationBanner(),
            const SizedBox(height: 4),
            _section(tr('ব্যক্তিগত তথ্য', 'Personal information')),
            _field(_name, tr('নাম', 'Name'), Icons.person_outline, V.required),
            _field(_phone, tr('ফোন নম্বর', 'Phone number'), Icons.phone, V.phone,
                keyboard: TextInputType.phone),
            // Admins don't have a village/union; only show these for
            // farmer/buyer accounts.
            if (!me.isAdmin) ...[
              _field(_village, S.village, Icons.location_on_outlined,
                  V.required),
              _field(_union, S.union, Icons.map_outlined, V.required),
            ],
            _field(_nid, S.nidNumber, Icons.badge_outlined, null,
                keyboard: TextInputType.number),
            if (me.isFarmer)
              _field(
                _totalLand,
                tr('${S.totalLand} (একর)', '${S.totalLand} (acres)'),
                Icons.terrain_outlined,
                (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  return Bn.parseDouble(v) == null
                      ? tr('সঠিক সংখ্যা দিন', 'Enter a valid number')
                      : null;
                },
                keyboard:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            const SizedBox(height: 8),
            _section(S.paymentInfo),
            _field(_bkash, tr('বিকাশ নম্বর', 'bKash number'), Icons.phone_android, null,
                keyboard: TextInputType.phone),
            _field(_nagad, tr('নগদ নম্বর', 'Nagad number'), Icons.phone_android, null,
                keyboard: TextInputType.phone),
            _field(_bank, tr('ব্যাংক অ্যাকাউন্ট', 'Bank account'),
                Icons.account_balance_outlined, null),
            const SizedBox(height: 10),
            OrganicButton(
              label: tr('সংরক্ষণ করুন', 'Save'),
              icon: Icons.check,
              size: OrganicButtonSize.large,
              fullWidth: true,
              loading: _saving,
              onPressed: () => _submit(me),
            ),
            const SizedBox(height: 8),
            OrganicButton(
              onPressed: _saving
                  ? null
                  : () {
                      if (context.canPop()) context.pop();
                    },
              label: S.cancel,
              variant: OrganicButtonVariant.ghost,
              fullWidth: true,
            ),
            if (_hasPasswordProvider()) ...[
              const SizedBox(height: 18),
              OrganicButton(
                onPressed: _saving
                    ? null
                    : () => context.push('/change-password'),
                icon: Icons.lock_reset,
                label: tr('পাসওয়ার্ড পরিবর্তন', 'Change password'),
                variant: OrganicButtonVariant.secondary,
                fullWidth: true,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Only email/password users can change their password — Google users
  /// authenticate via Google and don't have a Firebase-managed password.
  bool _hasPasswordProvider() {
    final user = ref.read(firebaseAuthProvider).currentUser;
    return user?.providerData.any((p) => p.providerId == 'password') ?? false;
  }

  Widget _buildEmailVerificationBanner() {
    final user = ref.read(firebaseAuthProvider).currentUser;
    // No email at all (shouldn't happen for signed-in users, but guard
    // anyway so we don't render a misleading banner).
    if (user == null || (user.email ?? '').isEmpty) {
      return const SizedBox.shrink();
    }
    final verified = _emailVerifiedOverride ?? user.emailVerified;
    if (verified) {
      return Row(
        children: [
          const Icon(Icons.verified, color: AppColors.accent, size: 18),
          const SizedBox(width: 6),
          Text(
            tr('ইমেইল যাচাইকৃত ✓', 'Email verified ✓'),
            style: TextStyle(
              color: AppColors.accent,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('ইমেইল যাচাই করুন', 'Verify your email'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr(
              'আপনার ইমেইল ঠিকানাটি এখনও যাচাই করা হয়নি। ইনবক্সে পাঠানো লিংকে ক্লিক করে যাচাই সম্পন্ন করুন।',
              'Your email address has not been verified yet. Click the link sent to your inbox to complete verification.',
            ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OrganicButton(
                  onPressed: _sendingVerification ? null : _sendVerification,
                  icon: Icons.mail_outline,
                  label: tr('যাচাইকরণ ইমেইল পাঠান',
                      'Send verification email'),
                  variant: OrganicButtonVariant.warning,
                  fullWidth: true,
                  loading: _sendingVerification,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _checkingVerification ? null : _checkVerification,
                icon: _checkingVerification
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh, size: 18),
                label: Text(tr('চেক করুন', 'Check')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _sendVerification() async {
    setState(() => _sendingVerification = true);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .sendEmailVerificationLink();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('যাচাইকরণ ইমেইল পাঠানো হয়েছে — ইনবক্স দেখুন',
              'Verification email sent — check your inbox')),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    } finally {
      if (mounted) setState(() => _sendingVerification = false);
    }
  }

  Future<void> _checkVerification() async {
    setState(() => _checkingVerification = true);
    try {
      final verified = await ref
          .read(authControllerProvider.notifier)
          .reloadAndCheckEmailVerified();
      if (!mounted) return;
      setState(() => _emailVerifiedOverride = verified);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(verified
              ? tr('ইমেইল যাচাইকৃত ✓', 'Email verified ✓')
              : tr('এখনও যাচাই হয়নি — ইনবক্সে লিংকে ক্লিক করুন',
                  'Not verified yet — click the link in your inbox')),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    } finally {
      if (mounted) setState(() => _checkingVerification = false);
    }
  }

  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?)? validator, {
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters:
            keyboard == null ? null : LocaleDigitFormatter.list,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
        ),
        validator: validator,
      ),
    );
  }
}
