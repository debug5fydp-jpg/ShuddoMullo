import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/update_dialog.dart';
import '../providers/update_providers.dart';

/// Fires a one-shot update check after the first frame of the hosting
/// screen and surfaces [showUpdateDialog] if a newer version is available.
/// Used by all three role dashboards so every user gets the prompt on
/// app-open regardless of which shell they land in.
///
/// The static [_checked] guard means the dialog only tries to show once
/// per cold-start — if the user dismisses it, switching tabs and coming
/// back doesn't re-open it until the next launch.
class UpdateCheckBootstrap extends ConsumerStatefulWidget {
  const UpdateCheckBootstrap({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<UpdateCheckBootstrap> createState() =>
      _UpdateCheckBootstrapState();
}

class _UpdateCheckBootstrapState extends ConsumerState<UpdateCheckBootstrap> {
  static bool _checked = false;

  @override
  void initState() {
    super.initState();
    // The update check downloads APKs through dio + path_provider +
    // open_filex — all native-only. Skip on web entirely; web users
    // always get the latest build on tab refresh because Firebase
    // Hosting serves the freshest deploy.
    if (kIsWeb) return;
    if (_checked) return;
    _checked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    try {
      final info = await ref.read(updateCheckerProvider).checkForUpdate();
      if (info != null && mounted) {
        showUpdateDialog(context, info);
      }
    } on Object catch (_) {
      // Silent — a failed update check should never break the dashboard.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
