import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Fetches the singleton `app_config/settings` Firestore doc that drives the
/// in-app update system. One-shot reads only — the update check fires once
/// at app-open, not continuously.
class AppConfigService {
  AppConfigService(this._firestore);

  final FirebaseFirestore _firestore;

  /// Dotted Firestore path to the shared config doc.
  static const String docPath = 'app_config/settings';

  Future<Map<String, dynamic>?> fetchAppConfig() async {
    try {
      final doc = await _firestore.doc(docPath).get();
      return doc.data();
    } catch (e) {
      debugPrint('[AppConfigService] fetchAppConfig error: $e');
      return null;
    }
  }
}
