import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/widgets/responsive_body.dart';
import '../../../data/models/user_profile.dart';
import 'widgets/google_signin_button.dart';

/// First-run screen prompting the user to pick a role before creating an
/// account. Three cards — Farmer / Buyer / Admin — each navigates to
/// signup with the role pre-filled.
class RoleSelectScreen extends StatelessWidget {
  const RoleSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        // Wrapped in SingleChildScrollView so the column can scroll on
        // shorter devices — the earlier fixed Column + Spacer combo
        // overflowed by ~250 px on 5.5" screens once the English copy
        // (slightly longer than Bangla) was added.
        child: ResponsiveBody(
          maxWidth: 480,
          child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.accentBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.eco,
                        color: AppColors.accentLight),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          S.appName,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                        Text(
                          S.appTagline,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
              Text(
                tr('আপনি কোন ভূমিকায় ব্যবহার করবেন?',
                    'Which role will you use?'),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr('আপনার সঠিক ভূমিকা বাছাই করুন', 'Select your role'),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 32),
              _RoleCard(
                role: UserRole.farmer,
                title: S.roleFarmer,
                subtitle: tr(
                    'ফসল যোগ করুন, খরচ হিসাব করুন ও ন্যায্য দামে বিক্রি করুন',
                    'Add crops, track costs, and sell at fair prices'),
                icon: Icons.grass,
                color: AppColors.accentLight,
                bg: AppColors.accentBg,
              ),
              const SizedBox(height: 16),
              _RoleCard(
                role: UserRole.buyer,
                title: S.roleBuyer,
                subtitle: tr('কৃষকদের কাছ থেকে সরাসরি ফসল সংগ্রহ করুন',
                    'Source crops directly from farmers'),
                icon: Icons.local_shipping,
                color: AppColors.statOrange,
                bg: AppColors.statOrangeBg,
              ),
              const SizedBox(height: 16),
              _RoleCard(
                role: UserRole.admin,
                title: S.roleAdmin,
                subtitle: tr('ব্যবহারকারী ও লেনদেন পরিচালনা',
                    'Manage users and transactions'),
                icon: Icons.admin_panel_settings,
                color: AppColors.statBlue,
                bg: AppColors.statBlueBg,
              ),
              const SizedBox(height: 32),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      tr('অথবা', 'or'),
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),
              const GoogleSignInButton(
                  label: 'Continue with Google'),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.push('/login'),
                child: Text(tr('ইতিমধ্যেই একাউন্ট আছে? সাইন ইন করুন',
                    'Already have an account? Sign in')),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final UserRole role;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/signup', extra: role),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}
