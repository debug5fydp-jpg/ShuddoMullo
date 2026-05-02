import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/editable_avatar.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/providers.dart';
import '../providers/auth_controller.dart';

/// Shown to a Google-authenticated user whose Firestore profile doc
/// doesn't exist yet. Collects the role + phone + village + union and
/// writes the profile via AuthController.completeGoogleProfile.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState
    extends ConsumerState<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  UserRole _role = UserRole.farmer;
  late final TextEditingController _name;
  final _phone = TextEditingController();
  final _village = TextEditingController();
  final _union = TextEditingController();
  String? _uploadedPhotoUrl;

  @override
  void initState() {
    super.initState();
    final fbUser = ref.read(authRepositoryProvider).currentUser;
    _name = TextEditingController(text: fbUser?.displayName ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _village.dispose();
    _union.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await ref.read(authControllerProvider.notifier).completeGoogleProfile(
            role: _role,
            name: _name.text.trim(),
            phone: Bn.toLatin(_phone.text).trim(),
            village: _village.text.trim(),
            union: _union.text.trim(),
            photoUrl: _uploadedPhotoUrl,
          );
      // Router redirect will pick up the new profile and route to the
      // role-specific shell.
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).isLoading;
    final fbUser = ref.read(authRepositoryProvider).currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        // Back here isn't a simple pop — the user is mid-Google-signin
        // with no Firestore profile yet, so just popping would leave
        // them signed-in-but-profileless and the router would bounce
        // them right back. Signing out makes the router redirect to
        // /role, giving a real escape hatch.
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: tr('বাতিল', 'Cancel'),
          onPressed: () =>
              ref.read(authControllerProvider.notifier).signOut(),
        ),
        title: Text(tr('প্রোফাইল সম্পূর্ণ করুন', 'Complete your profile')),
      ),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 480,
          child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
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
                      uid: fbUser?.uid ?? '',
                      photoUrl: _uploadedPhotoUrl ?? fbUser?.photoURL,
                      radius: 28,
                      persist: false,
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
                            fbUser?.displayName ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            fbUser?.email ?? '',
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
              const SizedBox(height: 20),
              Text(
                tr('আপনার ভূমিকা বাছাই করুন', 'Select your role'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              _RoleRadio(
                role: UserRole.farmer,
                label: S.roleFarmer,
                group: _role,
                onChanged: (v) => setState(() => _role = v),
              ),
              _RoleRadio(
                role: UserRole.buyer,
                label: S.roleBuyer,
                group: _role,
                onChanged: (v) => setState(() => _role = v),
              ),
              _RoleRadio(
                role: UserRole.admin,
                label: S.roleAdmin,
                group: _role,
                onChanged: (v) => setState(() => _role = v),
              ),
              const SizedBox(height: 18),
              _field(_name, tr('নাম', 'Name'), Icons.person_outline, V.required),
              _field(_phone, tr('ফোন নম্বর', 'Phone number'), Icons.phone, V.phone,
                  keyboard: TextInputType.phone),
              // Admins don't belong to a village/union — hide the fields
              // reactively when the role radio is flipped to admin.
              if (_role != UserRole.admin) ...[
                _field(_village, S.village, Icons.location_on_outlined,
                    V.required),
                _field(_union, S.union, Icons.map_outlined, V.required),
              ],
              const SizedBox(height: 10),
              OrganicButton(
                label: tr('সংরক্ষণ করুন', 'Save'),
                icon: Icons.check,
                size: OrganicButtonSize.large,
                fullWidth: true,
                loading: loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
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

class _RoleRadio extends StatelessWidget {
  const _RoleRadio({
    required this.role,
    required this.label,
    required this.group,
    required this.onChanged,
  });

  final UserRole role;
  final String label;
  final UserRole group;
  final ValueChanged<UserRole> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = role == group;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => onChanged(role),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.accent : AppColors.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
