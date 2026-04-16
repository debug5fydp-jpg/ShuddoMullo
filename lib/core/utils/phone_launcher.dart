import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the dialer on the given phone number. Shows a snackbar if the
/// number is empty or the OS refuses the tel: launch.
Future<void> launchDial(BuildContext context, String phone) async {
  final cleaned = phone.trim();
  if (cleaned.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ফোন নম্বর নেই')),
    );
    return;
  }
  final uri = Uri(scheme: 'tel', path: cleaned);
  final ok = await launchUrl(uri);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ডায়ালার খোলা যায়নি')),
    );
  }
}
