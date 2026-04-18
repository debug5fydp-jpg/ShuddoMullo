import 'package:flutter/material.dart';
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
    );
  }
}
