import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_locale.dart';

/// Opens the dialer on the given phone number. Shows a snackbar if the
/// number is empty or the OS refuses the tel: launch.
Future<void> launchDial(BuildContext context, String phone) async {
  final cleaned = phone.trim();
  if (cleaned.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(tr('ফোন নম্বর নেই', 'No phone number'))),
    );
    return;
  }
  final uri = Uri(scheme: 'tel', path: cleaned);
  final ok = await launchUrl(uri);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(tr('ডায়ালার খোলা যায়নি', 'Could not open dialer')),
      ),
    );
  }
}
