import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_locale.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'main.dart';

/// Root widget. The router + theme + Bangla locale set here apply globally.
class ShuddhoMulloApp extends ConsumerWidget {
  const ShuddhoMulloApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    // Watching the locale provider makes MaterialApp rebuild when the
    // user flips the language switcher — which cascades through every
    // Text(S.foo) getter because those now read AppLocale.current at
    // build time.
    final locale = ref.watch(appLocaleProvider);
    return MaterialApp.router(
      title: 'ShuddhoMullo',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: rootScaffoldMessengerKey,
      theme: AppTheme.light(),
      locale: locale.flutterLocale,
      supportedLocales: const [
        Locale('bn', 'BD'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      // Wrap the router output with an AnnotatedRegion so every screen
      // WITHOUT its own AppBar (dashboards, auth flow) inherits dark
      // status-bar icons — otherwise the phone's clock / battery /
      // signal indicators render as white-on-cream and vanish. AppBars
      // provide their own overlay style through AppBarTheme and override
      // this when they're visible.
      builder: (context, child) {
        // Keying the wrapped subtree on the locale code forces a
        // full rebuild whenever the user flips Bangla ↔ English.
        // Without this the cached page widgets in GoRouter's stack
        // keep their old tr()/S.foo strings until the next route
        // change or page reload — locale changes appeared to do
        // nothing until the user refreshed.
        final wrapped = AnnotatedRegion<SystemUiOverlayStyle>(
          key: ValueKey('locale-${locale.code}'),
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          child: child ?? const SizedBox.shrink(),
        );
        // Bump every Text widget up 15% on desktop web so headings,
        // buttons, and body copy read at "website" size instead of
        // phone size. Mobile + native keep their native typography.
        if (kIsWeb && MediaQuery.sizeOf(context).width >= 900) {
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.15),
            ),
            child: wrapped,
          );
        }
        return wrapped;
      },
    );
  }
}
