import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/language_menu.dart';
import '../../../core/widgets/organic_button.dart';

// Bumped to v2 when the welcome carousel was redesigned around the
// six pre-illustrated slide PNGs. Anyone who already cleared v1
// should still see v2 once so they catch the new flow; after that,
// the flag persists and they skip straight to /landing as before.
const _welcomeSeenKey = 'welcome_seen_v2';

/// Gate that runs once per device. If the user has already finished the
/// welcome carousel before, we silently skip it and route them straight
/// to the main landing page; otherwise we render the [WelcomeScreen]
/// carousel below.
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

/// Six full-bleed image slides explaining how ShuddhoMullo works
/// (registration → NID → listing → fair-price → platform fee →
/// orders/payments). The slides ship as designed PNGs under
/// `assets/images/welcome/` — text, icons, layout are all pre-baked.
/// This screen's job is just to:
///
///   • show one slide at a time, auto-advancing every 5 seconds
///   • give the user Next / Previous controls so they can take it at
///     their own pace (manual interaction pauses the auto-timer for
///     a few seconds before resuming)
///   • on the last slide, surface a "Get Started" CTA that flips the
///     `welcome_seen_v1` flag in SharedPreferences and pushes them
///     into the main `/landing` flow
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _slidePaths = [
    'assets/images/welcome/slide_1.png',
    'assets/images/welcome/slide_2.png',
    'assets/images/welcome/slide_3.png',
    'assets/images/welcome/slide_4.png',
    'assets/images/welcome/slide_5.png',
    'assets/images/welcome/slide_6.png',
  ];

  static const _autoAdvanceInterval = Duration(seconds: 5);
  static const _pauseAfterManualInput = Duration(seconds: 8);

  final _pageController = PageController();
  Timer? _timer;
  int _index = 0;
  DateTime _lastManualInputAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _scheduleAutoAdvance();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _scheduleAutoAdvance() {
    _timer?.cancel();
    _timer = Timer.periodic(_autoAdvanceInterval, (_) {
      if (!mounted) return;
      // If the user just tapped Next/Prev or a dot, give them breathing
      // room — don't auto-advance until the pause window has passed.
      final since = DateTime.now().difference(_lastManualInputAt);
      if (since < _pauseAfterManualInput) return;
      // Last slide stops the timer — user must tap "Get Started" or
      // navigate manually back.
      if (_index >= _slidePaths.length - 1) return;
      _animateTo(_index + 1, manual: false);
    });
  }

  void _animateTo(int index, {required bool manual}) {
    final clamped = index.clamp(0, _slidePaths.length - 1);
    if (clamped == _index) return;
    if (manual) _lastManualInputAt = DateTime.now();
    _pageController.animateToPage(
      clamped,
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _startWebsite() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_welcomeSeenKey, true);
    if (!mounted) return;
    context.go('/landing');
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 980;
    final isLast = _index == _slidePaths.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(onSkip: _startWebsite),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slidePaths.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  // BoxFit.contain so the whole pre-designed slide is
                  // visible without cropping. Centred on a cream
                  // background that matches the surrounding chrome.
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isDesktop ? 64 : 12,
                      vertical: 12,
                    ),
                    child: Image.asset(
                      _slidePaths[i],
                      fit: BoxFit.contain,
                    ),
                  );
                },
              ),
            ),
            _SlideDots(
              count: _slidePaths.length,
              activeIndex: _index,
              onTap: (i) => _animateTo(i, manual: true),
            ),
            const SizedBox(height: 14),
            _ControlsRow(
              isDesktop: isDesktop,
              index: _index,
              total: _slidePaths.length,
              onPrevious: _index == 0
                  ? null
                  : () => _animateTo(_index - 1, manual: true),
              onNext: isLast
                  ? null
                  : () => _animateTo(_index + 1, manual: true),
              onStart: isLast ? _startWebsite : null,
            ),
            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }
}

/// Top bar with the leaf logo, app name, and a language menu + Skip
/// link (skip writes the welcome-seen flag and jumps to /landing, so
/// the user never gets stuck on the carousel).
class _TopBar extends StatelessWidget {
  const _TopBar({required this.onSkip});
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accentBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.eco, color: AppColors.accent, size: 22),
          ),
          const SizedBox(width: 10),
          Text(
            S.appName,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const Spacer(),
          const LanguageMenu(compact: true),
          const SizedBox(width: 10),
          TextButton(
            onPressed: onSkip,
            child: Text(
              tr('এড়িয়ে যান', 'Skip'),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated dot indicator at the bottom — taps jump straight to the
/// matching slide. Active dot is wider so the position is obvious at
/// a glance.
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
        for (var i = 0; i < count; i++)
          GestureDetector(
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == activeIndex ? 26 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == activeIndex
                    ? AppColors.primary
                    : AppColors.border,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bottom controls row: page counter on the left, Previous + Next /
/// Get Started buttons on the right. Buttons are nulled out at the
/// edges of the carousel (no Previous on slide 1, no Next on slide 6
/// — replaced with a prominent Get Started CTA there instead).
class _ControlsRow extends StatelessWidget {
  const _ControlsRow({
    required this.isDesktop,
    required this.index,
    required this.total,
    required this.onPrevious,
    required this.onNext,
    required this.onStart,
  });

  final bool isDesktop;
  final int index;
  final int total;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 64 : 20,
      ),
      child: Row(
        children: [
          Text(
            '${index + 1} / $total',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          if (onPrevious != null) ...[
            OrganicButton(
              label: tr('পূর্ববর্তী', 'Previous'),
              icon: Icons.arrow_back,
              variant: OrganicButtonVariant.secondary,
              size: OrganicButtonSize.medium,
              onPressed: onPrevious,
            ),
            const SizedBox(width: 10),
          ],
          if (onStart != null)
            OrganicButton(
              label: tr('শুরু করুন', 'Get Started'),
              icon: Icons.arrow_forward,
              size: OrganicButtonSize.large,
              onPressed: onStart,
            )
          else if (onNext != null)
            OrganicButton(
              label: tr('পরবর্তী', 'Next'),
              icon: Icons.arrow_forward,
              size: OrganicButtonSize.medium,
              onPressed: onNext,
            ),
        ],
      ),
    );
  }
}

/// Tiny placeholder shown while WelcomeGateScreen is reading
/// SharedPreferences — keeps the user from briefly seeing slide 1
/// before the gate decides to redirect them to /landing.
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
