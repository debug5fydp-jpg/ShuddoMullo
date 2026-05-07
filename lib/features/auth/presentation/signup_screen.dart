import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/utils/auth_error.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../data/models/user_profile.dart';
import '../providers/auth_controller.dart';

/// Role-aware signup. The role lands in through go_router's `extra` param
/// from the role-select card so the user never sees a role dropdown.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key, required this.role});

  final UserRole role;

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _village = TextEditingController();
  final _union = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    _village.dispose();
    _union.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signUp(
            email: _email.text.trim(),
            password: _password.text,
            name: _name.text.trim(),
            phone: Bn.toLatin(_phone.text).trim(),
            role: widget.role,
            village: _village.text.trim(),
            union: _union.text.trim(),
          );
      // The auth-state router will redirect based on the new profile's role.
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).isLoading;
    final roleLabel = switch (widget.role) {
      UserRole.farmer => S.roleFarmer,
      UserRole.buyer => S.roleBuyer,
      UserRole.admin => S.roleAdmin,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(tr('$roleLabel নিবন্ধন', '$roleLabel signup')),
      ),
      body: SafeArea(
        child: ResponsiveBody(
          maxWidth: 480,
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _field(
                  _name,
                  tr('নাম', 'Name'),
                  Icons.person_outline,
                  V.required,
                ),
                _field(
                  _phone,
                  tr('ফোন নম্বর', 'Phone number'),
                  Icons.phone,
                  V.phone,
                  keyboard: TextInputType.phone,
                ),
                _field(
                  _email,
                  tr('ইমেইল', 'Email'),
                  Icons.email_outlined,
                  V.email,
                  keyboard: TextInputType.emailAddress,
                ),
                _field(
                  _password,
                  tr('পাসওয়ার্ড', 'Password'),
                  Icons.lock_outline,
                  V.password,
                  obscure: _obscure,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                // Admins don't need a village/union — they manage the
                // platform rather than operate out of a specific locality.
                if (widget.role != UserRole.admin) ...[
                  _field(
                    _village,
                    S.village,
                    Icons.location_on_outlined,
                    V.required,
                  ),
                  _field(_union, S.union, Icons.map_outlined, V.required),
                ],
                const SizedBox(height: 16),
                OrganicButton(
                  label: S.signUp,
                  size: OrganicButtonSize.large,
                  fullWidth: true,
                  loading: loading,
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => context.push('/login'),
                  child: Text(
                    tr(
                      'ইতিমধ্যেই একাউন্ট আছে? সাইন ইন করুন',
                      'Already have an account? Sign in',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static bool _isNumeric(TextInputType? type) =>
      type == TextInputType.phone ||
      type == TextInputType.number ||
      type == const TextInputType.numberWithOptions(decimal: true) ||
      type == const TextInputType.numberWithOptions(signed: true);

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?) validator, {
    bool obscure = false,
    TextInputType? keyboard,
    Widget? suffix,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: keyboard,
        inputFormatters: _isNumeric(keyboard)
            ? LocaleDigitFormatter.list
            : null,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: suffix,
        ),
        validator: validator,
      ),
    );
  }
}
