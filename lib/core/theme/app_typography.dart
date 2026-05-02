import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../l10n/app_locale.dart';

/// Locale-aware typography helpers for distinctive web/app type.
///
/// English locale renders display headings in **Fraunces** — a variable
/// serif from David Jonathan Ross / Undercase Type with optical sizing
/// and a soft, agricultural character that suits the ShuddhoMullo brand
/// far better than generic sans defaults. Bangla locale stays on **Noto
/// Sans Bengali** because Fraunces lacks the script.
///
/// Body text and form copy keep using the global theme's Noto Sans
/// Bengali — these helpers only style display headings, eyebrow labels,
/// and large numerals where the editorial feel matters.
class AppType {
  AppType._();

  /// Big magazine-style display headline. Tightens letter-spacing on
  /// English (Fraunces feels denser at large sizes) and bumps line
  /// height up slightly on Bangla so vowel marks don't clip.
  static TextStyle display({
    required double size,
    FontWeight weight = FontWeight.w900,
    Color? color,
  }) {
    final isBn = AppLocale.current == AppLocale.bn;
    if (isBn) {
      return GoogleFonts.notoSansBengali(
        fontSize: size,
        fontWeight: weight,
        height: 1.12,
        letterSpacing: -size * 0.012,
        color: color,
      );
    }
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      height: 1.02,
      letterSpacing: -size * 0.025,
      color: color,
    );
  }

  /// Italic mid-size serif for editorial pull-quote moments — section
  /// summaries, the hero subheading, fair-price callouts. Falls back to
  /// regular Noto on Bangla (italic Bangla looks weird).
  static TextStyle quote({
    double size = 18,
    Color? color,
  }) {
    final isBn = AppLocale.current == AppLocale.bn;
    if (isBn) {
      return GoogleFonts.notoSansBengali(
        fontSize: size,
        fontWeight: FontWeight.w400,
        height: 1.55,
        color: color,
      );
    }
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: FontWeight.w400,
      fontStyle: FontStyle.italic,
      height: 1.5,
      color: color,
    );
  }

  /// Eyebrow label — uppercase + heavy tracking. Used above section
  /// headlines and on stat-tile captions so the layout reads like an
  /// editorial spread rather than a phone form.
  static TextStyle eyebrow({
    double size = 11,
    Color? color,
  }) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: FontWeight.w700,
      letterSpacing: 2.4,
      color: color,
    );
  }

  /// Big tabular numeral — for stat tiles + price displays. Uses
  /// Fraunces' variable optical-size axis at the highest setting so
  /// digits feel chiselled at large sizes. Bangla locale renders the
  /// same digits in Noto with extra weight.
  static TextStyle numeral({
    double size = 36,
    Color? color,
    FontWeight weight = FontWeight.w800,
  }) {
    final isBn = AppLocale.current == AppLocale.bn;
    if (isBn) {
      return GoogleFonts.notoSansBengali(
        fontSize: size,
        fontWeight: weight,
        height: 1.0,
        color: color,
      );
    }
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: weight,
      height: 0.98,
      letterSpacing: -size * 0.015,
      color: color,
    );
  }
}
