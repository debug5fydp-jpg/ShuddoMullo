import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'data/services/providers.dart';
import 'firebase_options.dart';

/// App entry point. Initialises Firebase from `firebase_options.dart`
/// before runApp so every Riverpod provider can assume Firebase is ready.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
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
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).init();
    });
  }

  @override
  Widget build(BuildContext context) => const ShuddhoMulloApp();
}
