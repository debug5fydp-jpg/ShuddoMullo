import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/language_menu.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/tracked_badge.dart';

const _welcomeSeenKey = 'welcome_seen_v1';

class WelcomeGateScreen extends StatefulWidget {
  const WelcomeGateScreen({super.key});

  @override
  State<WelcomeGateScreen> createState() => _WelcomeGateScreenState();
}

class _WelcomeGateScreenState extends State<WelcomeGateScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _resolveEntry();
  }

  Future<void> _resolveEntry() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool(_welcomeSeenKey) ?? false;
    if (!mounted) return;
    if (seen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/landing');
      });
      return;
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _WelcomeLoadingScreen();
    return const WelcomeScreen();
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final Timer _timer;
  int _index = 0;

  final List<_WelcomeSlide> _slides = const [
    _WelcomeSlide(
      titleBn: 'স্বাগতম',
      titleEn: 'Welcome',
      bodyBn: 'ShuddhoMullo এ কৃষক, ব্যবসায়ী, আর অ্যাডমিন একসাথে কাজ করে।',
      bodyEn: 'ShuddhoMullo brings farmers, traders, and admins into one flow.',
      stepNumber: 1,
      accent: AppColors.primary,
      icon: Icons.waving_hand_outlined,
    ),
    _WelcomeSlide(
      titleBn: 'মূল্য খুঁজুন',
      titleEn: 'Search Price',
      bodyBn: 'ফসল নির্বাচন করে ন্যায্য মূল্য ও বাজারের রেঞ্জ দেখুন।',
      bodyEn: 'Pick a crop and see the fair price plus the live market range.',
      stepNumber: 2,
      accent: AppColors.accent,
      icon: Icons.search,
    ),
    _WelcomeSlide(
      titleBn: 'মূল্য তুলনা করুন',
      titleEn: 'Compare Price',
      bodyBn: 'নিজের খরচ, বাজার দর, আর ShuddhoMullo fair price একসাথে দেখুন।',
      bodyEn:
          'Compare your cost, market rate, and ShuddhoMullo fair price together.',
      stepNumber: 3,
      accent: AppColors.statBlue,
      icon: Icons.compare_arrows,
    ),
    _WelcomeSlide(
      titleBn: 'বেশি দাম রিপোর্ট করুন',
      titleEn: 'Report Overpricing',
      bodyBn: 'কেউ অস্বাভাবিক বেশি দাম দিলে তা রিপোর্ট করুন।',
      bodyEn: 'Flag listings that look unfair or priced too high.',
      stepNumber: 4,
      accent: AppColors.warning,
      icon: Icons.report_outlined,
    ),
    _WelcomeSlide(
      titleBn: 'অ্যাডমিন যাচাই করে',
      titleEn: 'Admin Checks',
      bodyBn: 'অ্যাডমিন রিপোর্ট, NID, আর তালিকা দেখে সিদ্ধান্ত নেয়।',
      bodyEn:
          'Admin reviews the report, NID, and product listing before approving.',
      stepNumber: 5,
      accent: AppColors.statusTransport,
      icon: Icons.verified_outlined,
    ),
    _WelcomeSlide(
      titleBn: 'শুরু করুন',
      titleEn: 'Start Website',
      bodyBn: 'এখন মূল বাজারে ঢুকে আপনার কাজ শুরু করুন।',
      bodyEn: 'Enter the main website and start using the marketplace.',
      stepNumber: 6,
      accent: AppColors.statGreen,
      icon: Icons.arrow_forward,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      if (_index >= _slides.length - 1) {
        _timer.cancel();
        return;
      }
      setState(() => _index += 1);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _startWebsite() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_welcomeSeenKey, true);
    if (!mounted) return;
    context.go('/landing');
  }

  void _jumpTo(int index) {
    if (index < 0 || index >= _slides.length) return;
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 980;
    final slide = _slides[_index];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 48 : 20,
            vertical: 18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WelcomeTopBar(
                onStart: _index == _slides.length - 1 ? _startWebsite : null,
              ),
              const SizedBox(height: 18),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _SlideStage(
                    key: ValueKey(_index),
                    slide: slide,
                    isDesktop: isDesktop,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _SlideDots(
                count: _slides.length,
                activeIndex: _index,
                onTap: _jumpTo,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${_index + 1}/${_slides.length}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (_index == _slides.length - 1)
                    OrganicButton(
                      label: tr('শুরু করুন', 'Start Website'),
                      size: OrganicButtonSize.large,
                      onPressed: _startWebsite,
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

class _WelcomeTopBar extends StatelessWidget {
  const _WelcomeTopBar({required this.onStart});
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.accentBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.eco, color: AppColors.accent, size: 24),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.appName,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
            Text(
              tr('ফসলের ন্যায্য মূল্য', 'Fair crop pricing'),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const Spacer(),
        const LanguageMenu(compact: true),
        if (onStart != null) ...[
          const SizedBox(width: 12),
          OrganicButton(
            label: tr('শুরু করুন', 'Start Website'),
            variant: OrganicButtonVariant.secondary,
            size: OrganicButtonSize.small,
            onPressed: onStart,
          ),
        ],
      ],
    );
  }
}

class _SlideStage extends StatelessWidget {
  const _SlideStage({super.key, required this.slide, required this.isDesktop});
  final _WelcomeSlide slide;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    final card = _StepCard(slide: slide);
    final rail = _StepRail(slide: slide);

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 5, child: card),
          const SizedBox(width: 24),
          Expanded(flex: 7, child: rail),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 5, child: card),
        const SizedBox(height: 16),
        Expanded(flex: 5, child: rail),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.slide});
  final _WelcomeSlide slide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TrackedBadge(
            icon: slide.icon,
            label: tr('কিভাবে কাজ করে', 'How it works'),
          ),
          const SizedBox(height: 22),
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              color: slide.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(slide.icon, color: slide.accent, size: 34),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: slide.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              'Step ${slide.stepNumber}/6',
              style: TextStyle(
                color: slide.accent,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            tr(slide.titleBn, slide.titleEn),
            style: AppType.display(size: 40, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 14),
          Text(
            tr(slide.bodyBn, slide.bodyEn),
            style: const TextStyle(
              fontSize: 16,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            tr(
              'স্লাইডটি নিজে থেকে এগোবে। শেষ ধাপে Start Website দেখবেন।',
              'The slide advances automatically. Start Website appears on the last step.',
            ),
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRail extends StatelessWidget {
  const _StepRail({required this.slide});
  final _WelcomeSlide slide;

  @override
  Widget build(BuildContext context) {
    final flow = [
      ('Welcome', Icons.waving_hand_outlined, AppColors.primary),
      ('Search Price', Icons.search, AppColors.accent),
      ('Compare Price', Icons.compare_arrows, AppColors.statBlue),
      ('Report Overpricing', Icons.report_outlined, AppColors.warning),
      ('Admin Checks', Icons.verified_outlined, AppColors.statusTransport),
      ('Start Website', Icons.arrow_forward, AppColors.statGreen),
    ];

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('পুরো যাত্রা', 'Full flow'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < flow.length; i++) ...[
            _FlowRow(
              title: flow[i].$1,
              icon: flow[i].$2,
              color: flow[i].$3,
              active: flow[i].$1 == slide.titleEn,
              last: i == flow.length - 1,
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowRow extends StatelessWidget {
  const _FlowRow({
    required this.title,
    required this.icon,
    required this.color,
    required this.active,
    required this.last,
  });

  final String title;
  final IconData icon;
  final Color color;
  final bool active;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: active
                ? color.withValues(alpha: 0.12)
                : AppColors.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: active ? color.withValues(alpha: 0.3) : AppColors.border,
            ),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
                if (!last) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: 2,
                    height: 18,
                    margin: const EdgeInsets.only(left: 17),
                    color: AppColors.border,
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SlideDots extends StatelessWidget {
  const _SlideDots({
    required this.count,
    required this.activeIndex,
    required this.onTap,
  });

  final int count;
  final int activeIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++) ...[
          GestureDetector(
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == activeIndex ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == activeIndex ? AppColors.primary : AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _WelcomeLoadingScreen extends StatelessWidget {
  const _WelcomeLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.accentBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.eco, color: AppColors.accent, size: 28),
              ),
              const SizedBox(height: 18),
              Text(
                S.appName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Loading...',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeSlide {
  const _WelcomeSlide({
    required this.titleBn,
    required this.titleEn,
    required this.bodyBn,
    required this.bodyEn,
    required this.stepNumber,
    required this.accent,
    required this.icon,
  });

  final String titleBn;
  final String titleEn;
  final String bodyBn;
  final String bodyEn;
  final int stepNumber;
  final Color accent;
  final IconData icon;
}
