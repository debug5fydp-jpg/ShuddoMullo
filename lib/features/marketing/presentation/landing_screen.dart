import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';

/// Public marketing landing page shown at `/` on web for unauthenticated
/// visitors. Hero + 3-feature grid + CTA. Mobile users skip this — the
/// router redirect lands them straight on /role for a phone-first feel.
class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 900;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _Header(isDesktop: isDesktop),
              _Hero(isDesktop: isDesktop),
              _Features(isDesktop: isDesktop),
              _Roles(isDesktop: isDesktop),
              _Cta(isDesktop: isDesktop),
              _Footer(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.isDesktop});
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 20,
        vertical: 18,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.border),
        ),
      ),
      child: Row(
        children: [
          // Logo
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accentBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.eco, color: AppColors.accent, size: 22),
          ),
          const SizedBox(width: 10),
          Text(
            S.appName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const Spacer(),
          if (isDesktop) ...[
            _NavLink(
              label: tr('বৈশিষ্ট্য', 'Features'),
              onTap: () {},
            ),
            const SizedBox(width: 24),
            _NavLink(
              label: tr('কীভাবে কাজ করে', 'How it works'),
              onTap: () {},
            ),
            const SizedBox(width: 24),
            TextButton(
              onPressed: () => context.push('/login'),
              child: Text(
                tr('লগইন', 'Sign in'),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () => context.push('/role'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(tr('শুরু করুন', 'Get started')),
            ),
          ] else ...[
            ElevatedButton(
              onPressed: () => context.push('/role'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 10),
              ),
              child: Text(tr('শুরু', 'Start')),
            ),
          ],
        ],
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  const _NavLink({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Text(
          widget.label,
          style: TextStyle(
            color: _hover ? AppColors.accent : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.isDesktop});
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final headlineSize = isDesktop ? 56.0 : 36.0;
    final tagSize = isDesktop ? 18.0 : 16.0;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 24,
        vertical: isDesktop ? 96 : 48,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accentBg, AppColors.background],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      flex: 6,
                      child: _HeroCopy(
                          headlineSize: headlineSize, tagSize: tagSize),
                    ),
                    const SizedBox(width: 64),
                    Expanded(flex: 5, child: const _HeroIllustration()),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _HeroCopy(headlineSize: headlineSize, tagSize: tagSize),
                    const SizedBox(height: 32),
                    const _HeroIllustration(),
                  ],
                ),
        ),
      ),
    );
  }
}

class _HeroCopy extends StatelessWidget {
  const _HeroCopy({required this.headlineSize, required this.tagSize});
  final double headlineSize;
  final double tagSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.accentLight),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified,
                  color: AppColors.accent, size: 14),
              const SizedBox(width: 6),
              Text(
                tr('কৃষকদের ন্যায্য মূল্য নিশ্চিত করি',
                    'Fair prices for every farmer'),
                style: TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          tr(
            'কৃষক ও ব্যবসায়ীর মাঝে স্বচ্ছ সংযোগ',
            'Transparent crop trade,\ndirect from farm to buyer.',
          ),
          style: TextStyle(
            fontSize: headlineSize,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          tr(
            'ShuddhoMullo কৃষকদের প্রকৃত খরচ ও বাজার দরের ভিত্তিতে ন্যায্য মূল্য নির্ধারণ করে — মধ্যস্বত্বভোগী ছাড়াই।',
            'ShuddhoMullo computes a fair price from real production costs and live market rates — no middlemen, no guesswork.',
          ),
          style: TextStyle(
            fontSize: tagSize,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            ElevatedButton.icon(
              onPressed: () => context.push('/role'),
              icon: const Icon(Icons.arrow_forward),
              label: Text(tr('বিনামূল্যে শুরু করুন', 'Get started — free')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: () => context.push('/login'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 18),
                side: const BorderSide(color: AppColors.border, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                tr('লগইন', 'Sign in'),
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroIllustration extends StatelessWidget {
  const _HeroIllustration();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.05,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.eco,
                      color: AppColors.accent, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('আজকের ন্যায্য দর', "Today's fair price"),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr('৳৪২–৪৬ /কেজি', '৳42–46 / kg'),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            for (final row in [
              (tr('উৎপাদন খরচ', 'Production cost'), '৳28', '/kg'),
              (tr('মুনাফা মার্জিন', 'Profit margin'), '+18%', ''),
              (tr('বাজার দর', 'Market reference'), '৳40', '/kg'),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        row.$1,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      row.$2,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    if (row.$3.isNotEmpty)
                      Text(
                        row.$3,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Features extends StatelessWidget {
  const _Features({required this.isDesktop});
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final cards = [
      (
        Icons.calculate_outlined,
        tr('ন্যায্য মূল্য ইঞ্জিন', 'Fair price engine'),
        tr(
            'বীজ, সার, শ্রম, পরিবহন — সব খরচের ভিত্তিতে স্বয়ংক্রিয় মূল্য নির্ধারণ।',
            'Calculates a fair price from seed, fertilizer, labor, and transport costs.'),
      ),
      (
        Icons.verified_user_outlined,
        tr('NID যাচাইকরণ', 'NID verified profiles'),
        tr(
            'প্রতিটি কৃষক ও ব্যবসায়ী NID যাচাইকৃত — বিশ্বাসযোগ্য লেনদেন।',
            'Every farmer and buyer is NID-verified — every trade you can trust.'),
      ),
      (
        Icons.bar_chart_outlined,
        tr('লাইভ বাজার দর', 'Live market rates'),
        tr(
            'প্রতিদিনের বাজার দর অ্যাডমিন আপডেট করেন, ন্যায্য মূল্য রিয়েল-টাইম।',
            'Daily market rates from admins keep your fair price always current.'),
      ),
    ];
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 24,
        vertical: isDesktop ? 80 : 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              Text(
                tr('কেন ShuddhoMullo?', 'Why ShuddhoMullo?'),
                style: TextStyle(
                  fontSize: isDesktop ? 36 : 28,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  'কৃষক, ব্যবসায়ী ও অ্যাডমিন — তিন পক্ষের জন্য একটিই প্ল্যাটফর্ম।',
                  'One platform for farmers, traders, and admins.',
                ),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 48),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < cards.length; i++) ...[
                      Expanded(
                        child: _FeatureCard(
                          icon: cards[i].$1,
                          title: cards[i].$2,
                          body: cards[i].$3,
                        ),
                      ),
                      if (i < cards.length - 1) const SizedBox(width: 24),
                    ],
                  ],
                )
              else
                Column(
                  children: [
                    for (final c in cards)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _FeatureCard(
                          icon: c.$1,
                          title: c.$2,
                          body: c.$3,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatefulWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  State<_FeatureCard> createState() => _FeatureCardState();
}

class _FeatureCardState extends State<_FeatureCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        transform: Matrix4.translationValues(0, _hover ? -4 : 0, 0),
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: _hover ? AppColors.accentLight : AppColors.border,
          ),
          boxShadow: _hover
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(widget.icon, color: AppColors.accent, size: 26),
            ),
            const SizedBox(height: 20),
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.body,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Roles extends StatelessWidget {
  const _Roles({required this.isDesktop});
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final roles = [
      (
        Icons.grass,
        AppColors.accent,
        AppColors.accentBg,
        tr('কৃষক', 'Farmer'),
        tr(
            'ফসল যোগ করুন, খরচ লিখুন, ন্যায্য মূল্য পেয়ে সরাসরি বিক্রি করুন।',
            'List your crop, log your costs, and sell at a fair price.'),
      ),
      (
        Icons.local_shipping,
        AppColors.statOrange,
        AppColors.statOrangeBg,
        tr('ব্যবসায়ী / ক্রেতা', 'Trader / Buyer'),
        tr(
            'যাচাইকৃত কৃষকদের কাছ থেকে সরাসরি ফসল কিনুন, পরিবহন পরিকল্পনা করুন।',
            'Source crops directly from verified farmers and plan your trips.'),
      ),
      (
        Icons.admin_panel_settings,
        AppColors.statBlue,
        AppColors.statBlueBg,
        tr('অ্যাডমিন', 'Admin'),
        tr(
            'বাজার দর সেট করুন, NID যাচাই করুন, লেনদেন পর্যবেক্ষণ করুন।',
            'Set market rates, verify NIDs, and monitor every transaction.'),
      ),
    ];
    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 24,
        vertical: isDesktop ? 80 : 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('তিন ভূমিকা — এক প্ল্যাটফর্ম',
                    'Three roles, one platform'),
                style: TextStyle(
                  fontSize: isDesktop ? 32 : 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 32),
              for (final r in roles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _RoleRow(
                    icon: r.$1,
                    iconColor: r.$2,
                    iconBg: r.$3,
                    title: r.$4,
                    body: r.$5,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleRow extends StatelessWidget {
  const _RoleRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Cta extends StatelessWidget {
  const _Cta({required this.isDesktop});
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 24,
        vertical: isDesktop ? 80 : 48,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Container(
            padding:
                EdgeInsets.all(isDesktop ? 56 : 32),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              children: [
                Text(
                  tr(
                    'এখনই যোগ দিন — বিনামূল্যে',
                    'Join the demo — free',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isDesktop ? 36 : 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  tr(
                    'কয়েক ক্লিকেই আপনার ভূমিকা বেছে নিন এবং শুরু করুন।',
                    'Pick your role in a couple of clicks and get started.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 28),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => context.push('/role'),
                      icon: const Icon(Icons.arrow_forward),
                      label: Text(tr('শুরু করুন', 'Get started')),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 18),
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: () => context.push('/login'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        tr('লগইন করুন', 'Sign in'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(
        horizontal: 24,
        vertical: 32,
      ),
      child: Center(
        child: Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.eco,
                    color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Text(
                  S.appName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tr('© ২০২৬ ShuddhoMullo — সকল অধিকার সংরক্ষিত',
                  '© 2026 ShuddhoMullo. All rights reserved.'),
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
