import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Web-aware image preview for an [XFile] picked via image_picker.
///
/// On native (Android/iOS) the picked file lives at an OS path so
/// `Image.file` works. On web image_picker hands back a blob URL in
/// `xfile.path` and the `dart:io.File` constructor is unavailable, so
/// we fall back to `Image.network`. Wrapping this in one widget keeps
/// every call site on a single import — no `kIsWeb` branches needed
/// at the screens themselves.
class PickedImage extends StatelessWidget {
  const PickedImage({
    super.key,
    required this.file,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  final XFile file;
  final BoxFit fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return Image.network(
        file.path,
        fit: fit,
        width: width,
        height: height,
      );
    }
    return Image.file(
      File(file.path),
      fit: fit,
      width: width,
      height: height,
    );
  }
}

/// Same web-vs-native split as [PickedImage] but exposes the
/// `ImageProvider` rather than a widget — used by the
/// [DecorationImage] in the add-crop image picker tile.
ImageProvider pickedImageProvider(XFile file) {
  if (kIsWeb) {
    return NetworkImage(file.path);
  }
  return FileImage(File(file.path));
}
