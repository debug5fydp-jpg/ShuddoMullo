import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/services/cloudinary_service.dart';
import '../../data/services/providers.dart';
import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';

/// Circle avatar with a camera overlay that lets the user pick a new photo,
/// upload it to Cloudinary, and — when `persist` is true — write the
/// returned URL back to users/{uid}. For screens where the profile doc
/// doesn't exist yet (complete-profile first-run), set persist = false and
/// collect the URL via [onUploaded] instead.
class EditableAvatar extends ConsumerStatefulWidget {
  const EditableAvatar({
    super.key,
    required this.uid,
    required this.photoUrl,
    this.radius = 36,
    this.badgeColor = AppColors.accent,
    this.placeholderColor = AppColors.primary,
    this.persist = true,
    this.onUploaded,
  });

  final String uid;
  final String? photoUrl;
  final double radius;
  final Color badgeColor;
  final Color placeholderColor;

  /// When true (default), the new URL is written to `users/{uid}` immediately.
  /// When false, the parent must handle persistence via [onUploaded].
  final bool persist;

  /// Called with the uploaded secure URL after a successful upload. Fires
  /// regardless of whether [persist] is true — handy for parents that want
  /// to mirror the URL into local state.
  final ValueChanged<String>? onUploaded;

  @override
  ConsumerState<EditableAvatar> createState() => _EditableAvatarState();
}

class _EditableAvatarState extends ConsumerState<EditableAvatar> {
  bool _busy = false;
  String? _localUrl;

  Future<void> _pickAndUpload() async {
    if (_busy) return;
    final file = await CloudinaryService.pickFromGallery();
    if (file == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final url = await ref
          .read(cloudinaryServiceProvider)
          .uploadAvatar(file, uid: widget.uid);
      if (widget.persist) {
        await ref
            .read(firestoreProvider)
            .collection('users')
            .doc(widget.uid)
            .set({'profilePhotoUrl': url}, SetOptions(merge: true));
      } else {
        // No Firestore doc yet — the screen stream that normally feeds
        // widget.photoUrl won't rebuild us, so keep a local copy.
        setState(() => _localUrl = url);
      }
      widget.onUploaded?.call(url);
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('আপলোড ব্যর্থ: $e', 'Upload failed: $e'))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.radius;
    final effectiveUrl = _localUrl ?? widget.photoUrl;
    return GestureDetector(
      onTap: _pickAndUpload,
      child: Stack(
        children: [
          CircleAvatar(
            radius: r,
            backgroundColor: Colors.white,
            backgroundImage:
                effectiveUrl != null ? NetworkImage(effectiveUrl) : null,
            child: effectiveUrl == null
                ? Icon(Icons.person,
                    size: r * 1.1, color: widget.placeholderColor)
                : null,
          ),
          if (_busy)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(r),
                ),
                alignment: Alignment.center,
                child: const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              ),
            )
          else
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: widget.badgeColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.camera_alt,
                  size: 14,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
