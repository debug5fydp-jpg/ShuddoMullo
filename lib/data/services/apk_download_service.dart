import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// Downloads a remote APK to the app's temp directory then hands it off to
/// the Android system installer. Progress is reported as whole percentages
/// (0-100) so the dialog can drive both a linear progress bar and a
/// circular spinner without rounding noise.
class ApkDownloadService {
  ApkDownloadService._();

  static Future<bool> downloadAndInstall(
    String url,
    void Function(int progress) onProgress,
  ) async {
    try {
      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}/update.apk';

      await Dio().download(
        url,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            onProgress((received * 100 ~/ total).clamp(0, 100));
          }
        },
      );

      // open_filex handles the content:// URI conversion internally; no
      // FileProvider entry needed in the manifest.
      final result = await OpenFilex.open(filePath);
      return result.type == ResultType.done;
    } catch (e) {
      debugPrint('[ApkDownloadService] downloadAndInstall error: $e');
      return false;
    }
  }
}
