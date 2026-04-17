import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small 56×36 rounded thumbnail of the uploaded NID image that opens a
/// full-screen [InteractiveViewer]-backed viewer on tap. Shared by the
/// farmer + buyer profile screens.
class NidImageThumbnail extends StatelessWidget {
  const NidImageThumbnail({required this.imageUrl, super.key});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _openViewer(context, imageUrl),
      borderRadius: BorderRadius.circular(8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          width: 56,
          height: 36,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(
            width: 56,
            height: 36,
            color: AppColors.border,
          ),
          errorWidget: (_, __, ___) => Container(
            width: 56,
            height: 36,
            color: AppColors.border,
            alignment: Alignment.center,
            child: const Icon(Icons.broken_image_outlined, size: 16),
          ),
        ),
      ),
    );
  }

  static void _openViewer(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4,
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                  errorWidget: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
