import 'package:package_info_plus/package_info_plus.dart';

/// Holds the currently installed app version, loaded from pubspec.yaml via
/// package_info_plus at startup. The in-app update checker compares this
/// against the `latestVersion` field in Firestore's `app_config/settings`
/// document to decide whether to prompt the user.
class AppVersion {
  AppVersion._();

  /// Overwritten by [init] with the real installed version. The fallback
  /// keeps `_isNewer` comparisons safe if `init` somehow isn't awaited
  /// before the update check fires.
  static String current = '1.0.0';

  static Future<void> init() async {
    final info = await PackageInfo.fromPlatform();
    current = info.version;
  }
}
