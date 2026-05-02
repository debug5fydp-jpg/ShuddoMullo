import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'core/constants/app_version.dart';
import 'core/routing/app_router.dart';
import 'data/services/providers.dart';
import 'firebase_options.dart';

/// Global ScaffoldMessenger key so we can surface in-app SnackBars from
/// places without a BuildContext (e.g. the FCM foreground listener in
/// _Bootstrap). Wired onto MaterialApp.router in app.dart.
final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// App entry point. Initialises Firebase from `firebase_options.dart`
/// before runApp so every Riverpod provider can assume Firebase is ready.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Clean URLs on web — `/farmer/orders` instead of `/#/farmer/orders`.
  // No-op on Android/iOS so the same call site is safe everywhere.
  if (kIsWeb) {
    setUrlStrategy(PathUrlStrategy());
  }

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Load the installed version string so UpdateChecker can compare it
  // against Firestore `app_config/settings.latestVersion` on app open.
  await AppVersion.init();

  // Force the system status bar to render DARK icons on a transparent
  // background — the screens with no AppBar (farmer/buyer dashboards,
  // auth flow) sit over the cream AppColors.background, and the stock
  // light-mode status-bar icons were invisible against it. AppBars keep
  // their own systemOverlayStyle (light icons on dark green) via the
  // AppBarTheme, so this only affects screens that don't supply one.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(
    const ProviderScope(
      child: _Bootstrap(),
    ),
  );
}

/// Small wrapper so we can kick off the NotificationService's FCM permission
/// request once the app has its first frame — doing it here keeps main()
/// free of UI-side concerns.
class _Bootstrap extends ConsumerStatefulWidget {
  const _Bootstrap();
  @override
  ConsumerState<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends ConsumerState<_Bootstrap> {
  // Stream subscriptions so we can cancel on dispose — otherwise a hot
  // restart would stack multiple listeners.
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<RemoteMessage>? _foregroundSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).init();
      _wireFcmHandlers();
    });
  }

  @override
  void dispose() {
    _openedAppSub?.cancel();
    _foregroundSub?.cancel();
    super.dispose();
  }

  void _wireFcmHandlers() {
    // Cold-start: app launched by tapping a notification while terminated.
    FirebaseMessaging.instance.getInitialMessage().then((msg) {
      if (msg != null) _handleTap(msg);
    });

    // Background → foreground: user tapped a push while app was suspended.
    _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // Foreground: Android suppresses the system notification, so we surface
    // a SnackBar instead so the user still notices it. We rely on the global
    // ScaffoldMessenger key wired on MaterialApp.router.
    _foregroundSub = FirebaseMessaging.onMessage.listen((msg) {
      final notif = msg.notification;
      final title = notif?.title ?? msg.data['title'] as String?;
      final body = notif?.body ?? msg.data['body'] as String?;
      if (title == null && body == null) return;
      rootScaffoldMessengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(
            [title, body].whereType<String>().join(' — '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: 'দেখুন',
            onPressed: () => _handleTap(msg),
          ),
        ),
      );
    });
  }

  void _handleTap(RemoteMessage msg) {
    // If the data payload carries an explicit `route`, honour it — lets a
    // Cloud Function (or Firebase Console) deep-link into e.g. an order
    // detail page. Otherwise fall back to the in-app inbox.
    final route = msg.data['route'] as String?;
    final target = (route != null && route.isNotEmpty) ? route : '/notifications';
    try {
      // Read (not watch) — this callback fires outside the build phase.
      final router = ref.read(appRouterProvider);
      router.go(target);
    } on Object catch (e, st) {
      debugPrint('FCM tap navigation failed: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) => const ShuddhoMulloApp();
}
