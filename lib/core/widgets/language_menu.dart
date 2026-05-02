import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Compact language toggle for the web shell — drops into the
/// WebHeader and the public landing page so visitors and signed-in
/// users alike can flip between Bangla and English. Mobile keeps
/// using the drawer's bottom-sheet picker; this is the web parallel.
///
/// Renders as a small chip showing the active locale ("বাংলা" /
/// "English") with a globe icon. Tapping opens a popup with the two
/// options and a check next to the active one.
class LanguageMenu extends ConsumerWidget {
  const LanguageMenu({super.key, this.compact = false});

  /// `true` shrinks the chip — used on the unauthenticated landing
  /// nav where space is tighter and the chip sits next to a primary
  /// "Sign in" CTA.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appLocaleProvider);
    return PopupMenuButton<AppLocale>(
      tooltip: current.nativeName,
      offset: const Offset(0, 44),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      itemBuilder: (ctx) => [
        for (final locale in AppLocale.values)
          PopupMenuItem<AppLocale>(
            value: locale,
            child: Row(
              children: [
                Icon(
                  locale == current
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  size: 18,
                  color: locale == current
                      ? AppColors.accent
                      : AppColors.textMuted,
                ),
                const SizedBox(width: 10),
                Text(
                  locale.nativeName,
                  style: TextStyle(
                    fontWeight: locale == current
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
      onSelected: (locale) async {
        await ref.read(appLocaleProvider.notifier).setLocale(locale);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 6 : 8,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.language,
                size: 16, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(
              current == AppLocale.bn ? 'বাংলা' : 'EN',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
