import 'package:flutter/foundation.dart';

import '../../core/constants/app_version.dart';
import 'app_config_service.dart';

/// Parsed view of the remote Firestore config — everything the dialog needs
/// to render and drive the download. Null fields from Firestore are filtered
/// out upstream in [UpdateChecker.checkForUpdate].
class UpdateInfo {
  const UpdateInfo({
    required this.latestVersion,
    required this.updateUrl,
    required this.forceUpdate,
    this.changelog = const [],
  });

  final String latestVersion;
  final String updateUrl;
  final bool forceUpdate;
  final List<String> changelog;
}

/// Compares the installed [AppVersion.current] to the Firestore-hosted
/// `latestVersion` and, if newer, returns an [UpdateInfo] with the
/// arch-resolved download URL.
class UpdateChecker {
  UpdateChecker(AppConfigService configService) : _configService = configService;

  final AppConfigService _configService;

  Future<UpdateInfo?> checkForUpdate() async {
    final config = await _configService.fetchAppConfig();
    if (config == null) return null;

    final latestVersion = config['latestVersion'] as String?;
    final updateUrl = config['updateUrl'] as String?;
    final forceUpdate = config['forceUpdate'] as bool? ?? false;

    if (latestVersion == null || updateUrl == null) return null;
    if (!_isNewer(latestVersion, AppVersion.current)) return null;

    final rawChangelog = config['changelog'];
    final changelog =
        rawChangelog is List ? rawChangelog.cast<String>() : <String>[];

    return UpdateInfo(
      latestVersion: latestVersion,
      updateUrl: _resolveArchUrl(updateUrl),
      forceUpdate: forceUpdate,
      changelog: changelog,
    );
  }

  /// Replaces `{arch}` in the URL with the right APK split for the
  /// current device. Modern Android phones are overwhelmingly arm64;
  /// emulators are x86_64. We can't import `dart:ffi` (web blocks it)
  /// and Flutter doesn't expose ABI directly, so we infer from
  /// [defaultTargetPlatform] — the update flow is gated to native
  /// anyway (UpdateCheckBootstrap short-circuits on web).
  String _resolveArchUrl(String url) {
    if (!url.contains('{arch}')) return url;
    final arch = switch (defaultTargetPlatform) {
      // Android desktop emulators run x86_64; everything else on
      // physical Android is arm64 in practice.
      TargetPlatform.android => 'arm64',
      _ => 'arm64',
    };
    return url.replaceAll('{arch}', arch);
  }

  /// Simple semver-ish compare on the first three numeric segments. Uses
  /// `int.tryParse` so a malformed remote version won't crash startup.
  bool _isNewer(String remote, String local) {
    final remoteParts = remote.split('.').map(int.tryParse).toList();
    final localParts = local.split('.').map(int.tryParse).toList();
    for (var i = 0; i < 3; i++) {
      final r = (i < remoteParts.length ? remoteParts[i] : 0) ?? 0;
      final l = (i < localParts.length ? localParts[i] : 0) ?? 0;
      if (r > l) return true;
      if (r < l) return false;
    }
    return false;
  }
}
