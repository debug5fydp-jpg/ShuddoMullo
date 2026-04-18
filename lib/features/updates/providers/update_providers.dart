import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/services/app_config_service.dart';
import '../../../data/services/providers.dart';
import '../../../data/services/update_checker.dart';

/// Feature-scoped providers for the in-app update system. Kept out of the
/// root `providers.dart` so the update plumbing can live entirely in its
/// own feature folder.

final appConfigServiceProvider = Provider<AppConfigService>(
  (ref) => AppConfigService(ref.watch(firestoreProvider)),
);

final updateCheckerProvider = Provider<UpdateChecker>(
  (ref) => UpdateChecker(ref.watch(appConfigServiceProvider)),
);
