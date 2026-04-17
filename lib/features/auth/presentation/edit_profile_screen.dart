import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/editable_avatar.dart';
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
    _name.text = me.name;
    _phone.text = me.phone;
    _village.text = me.village;
    _union.text = me.union;
    _nid.text = me.nidNumber ?? '';
    _totalLand.text =
        me.totalLandAcres != null ? me.totalLandAcres!.toString() : '';
    _bkash.text = me.bkashNumber ?? '';
    _nagad.text = me.nagadNumber ?? '';
    _bank.text = me.bankAccount ?? '';
    _uploadedPhotoUrl = me.profilePhotoUrl;
  }

  Future<void> _submit(UserProfile me) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final updated = me.copyWith(
        name: _name.text.trim(),
        phone: _phone.text.trim(),
        village: _village.text.trim(),
        union: _union.text.trim(),
        nidNumber: _nid.text.trim().isEmpty ? null : _nid.text.trim(),
        totalLandAcres: me.isFarmer
            ? double.tryParse(_totalLand.text.trim())
            : me.totalLandAcres,
        bkashNumber: _bkash.text.trim().isEmpty ? null : _bkash.text.trim(),
        nagadNumber: _nagad.text.trim().isEmpty ? null : _nagad.text.trim(),
        bankAccount: _bank.text.trim().isEmpty ? null : _bank.text.trim(),
        profilePhotoUrl: _uploadedPhotoUrl,
      );
      await ref.read(authRepositoryProvider).updateProfile(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('প্রোফাইল আপডেট হয়েছে')),
      );
      if (context.canPop()) context.pop();
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ত্রুটি: $e')),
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
      title: 'প্রোফাইল ${S.edit}',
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
            _section('ব্যক্তিগত তথ্য'),
            _field(_name, 'নাম', Icons.person_outline, V.required),
            _field(_phone, 'ফোন নম্বর', Icons.phone, V.phone,
                keyboard: TextInputType.phone),
            _field(_village, S.village, Icons.location_on_outlined, V.required),
            _field(_union, S.union, Icons.map_outlined, V.required),
            _field(_nid, S.nidNumber, Icons.badge_outlined, null,
                keyboard: TextInputType.number),
            if (me.isFarmer)
              _field(
                _totalLand,
                '${S.totalLand} (একর)',
                Icons.terrain_outlined,
                (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  return double.tryParse(v.trim()) == null
                      ? 'সঠিক সংখ্যা দিন'
                      : null;
                },
                keyboard:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
            const SizedBox(height: 8),
            _section(S.paymentInfo),
            _field(_bkash, 'বিকাশ নম্বর', Icons.phone_android, null,
                keyboard: TextInputType.phone),
            _field(_nagad, 'নগদ নম্বর', Icons.phone_android, null,
                keyboard: TextInputType.phone),
            _field(_bank, 'ব্যাংক অ্যাকাউন্ট',
                Icons.account_balance_outlined, null),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _saving ? null : () => _submit(me),
              child: _saving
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
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () {
                      if (context.canPop()) context.pop();
                    },
              child: const Text(S.cancel),
            ),
            if (_hasPasswordProvider()) ...[
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _saving
                    ? null
                    : () => context.push('/change-password'),
                icon: const Icon(Icons.lock_reset),
                label: const Text('পাসওয়ার্ড পরিবর্তন'),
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
            'ইমেইল যাচাইকৃত ✓',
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
            children: const [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'ইমেইল যাচাই করুন',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'আপনার ইমেইল ঠিকানাটি এখনও যাচাই করা হয়নি। ইনবক্সে পাঠানো লিংকে ক্লিক করে যাচাই সম্পন্ন করুন।',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _sendingVerification ? null : _sendVerification,
                  icon: _sendingVerification
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.mail_outline, size: 18),
                  label: const Text('যাচাইকরণ ইমেইল পাঠান'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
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
                label: const Text('চেক করুন'),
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
        const SnackBar(
          content: Text('যাচাইকরণ ইমেইল পাঠানো হয়েছে — ইনবক্স দেখুন'),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ত্রুটি: $e')),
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
              ? 'ইমেইল যাচাইকৃত ✓'
              : 'এখনও যাচাই হয়নি — ইনবক্সে লিংকে ক্লিক করুন'),
        ),
      );
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ত্রুটি: $e')),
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
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
        ),
        validator: validator,
      ),
    );
  }
}
