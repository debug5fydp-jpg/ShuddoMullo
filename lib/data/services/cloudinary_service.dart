import 'package:cloudinary_public/cloudinary_public.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

/// Thin wrapper over cloudinary_public so the rest of the app never imports
/// the SDK directly. Uses an unsigned upload preset — safe to ship in the
/// APK because Cloudinary enforces per-preset rules (format, size, folder)
/// server-side.
class CloudinaryService {
  CloudinaryService()
      : _cloudinary = CloudinaryPublic(cloudName, uploadPreset, cache: false);

  // Public for tests + for sanity logs. Values come from the dashboard at
  // console.cloudinary.com — the unsigned preset restricts what can be
  // uploaded, so leaking these is fine for a demo app.
  static const String cloudName = 'dkgt9xh3n';
  static const String uploadPreset = 'shuddhomullo_unsigned';

  final CloudinaryPublic _cloudinary;

  /// Pick a photo from the gallery and let caller drive compression/quality.
  /// Returns null when the user dismisses the picker.
  static Future<XFile?> pickFromGallery() async {
    final picker = ImagePicker();
    return picker.pickImage(
      source: ImageSource.gallery,
      // Light-touch downscale before upload — Cloudinary will still re-encode
      // via the preset's incoming transformation, but this shrinks the wire
      // payload on slow rural connections.
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
  }

  /// Upload a crop photo, returns the secure https URL to persist.
  Future<String> uploadCropPhoto(XFile file, {required String farmerId}) {
    return _upload(file, folder: 'shuddhomullo/crops/$farmerId');
  }

  /// Upload an avatar, returns the secure https URL to persist.
  Future<String> uploadAvatar(XFile file, {required String uid}) {
    return _upload(file, folder: 'shuddhomullo/avatars/$uid');
  }

  Future<String> _upload(XFile file, {required String folder}) async {
    // On web image_picker hands back an XFile whose `path` is a blob:
    // URL — `CloudinaryFile.fromFile` expects an OS path, so we read the
    // bytes and use the in-memory variant instead. On Android/iOS the
    // path is real and `fromFile` is preferred (avoids double-buffering
    // a large image in memory).
    final cloudinaryFile = kIsWeb
        ? CloudinaryFile.fromBytesData(
            await file.readAsBytes(),
            identifier: file.name,
            resourceType: CloudinaryResourceType.Image,
            folder: folder,
          )
        : CloudinaryFile.fromFile(
            file.path,
            resourceType: CloudinaryResourceType.Image,
            folder: folder,
          );
    final response = await _cloudinary.uploadFile(cloudinaryFile);
    return response.secureUrl;
  }
}
