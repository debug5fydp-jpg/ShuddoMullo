import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/utils/validators.dart';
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
      await ref.read(authControllerProvider.notifier).signUp(
            email: _email.text.trim(),
            password: _password.text,
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            role: widget.role,
            village: _village.text.trim(),
            union: _union.text.trim(),
          );
      // The auth-state router will redirect based on the new profile's role.
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('নিবন্ধন ব্যর্থ: $e')),
      );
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
      appBar: AppBar(title: Text('$roleLabel নিবন্ধন')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _field(_name, 'নাম', Icons.person_outline, V.required),
              _field(_phone, 'ফোন নম্বর', Icons.phone, V.phone,
                  keyboard: TextInputType.phone),
              _field(_email, 'ইমেইল', Icons.email_outlined, V.email,
                  keyboard: TextInputType.emailAddress),
              _field(
                _password,
                'পাসওয়ার্ড',
                Icons.lock_outline,
                V.password,
                obscure: _obscure,
                suffix: IconButton(
                  icon: Icon(_obscure
                      ? Icons.visibility_off
                      : Icons.visibility),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              _field(_village, S.village, Icons.location_on_outlined,
                  V.required),
              _field(_union, S.union, Icons.map_outlined, V.required),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: loading ? null : _submit,
                child: loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(S.signUp),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => context.go('/login'),
                child: const Text('ইতিমধ্যেই একাউন্ট আছে? লগইন করুন'),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
