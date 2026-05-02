import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/picked_image.dart';
import '../../../data/models/notification_item.dart';
import '../../../data/models/user_profile.dart';
import '../../../data/services/cloudinary_service.dart';
import '../../../data/services/providers.dart';

/// Dedicated screen for NID card verification. Lets the user enter/adjust
/// their NID number, upload a photo of the card, and submit for admin
/// review. The submit flips `nidVerified` to false so we return to the
/// pending state on re-submission.
class NidVerificationScreen extends ConsumerStatefulWidget {
  const NidVerificationScreen({super.key});

  @override
  ConsumerState<NidVerificationScreen> createState() =>
      _NidVerificationScreenState();
}

class _NidVerificationScreenState extends ConsumerState<NidVerificationScreen> {
  final _nid = TextEditingController();
  String? _uploadedUrl;
  // Local preview of the freshly picked image. When non-null we prefer
  // showing this over the network URL so the user sees feedback immediately
  // (before the upload round-trip finishes).
  XFile? _pickedImage;
  bool _prefilled = false;
  bool _uploading = false;
  bool _saving = false;
  bool _allowEdit = false;

  @override
  void dispose() {
    _nid.dispose();
    super.dispose();
  }

  void _prefill(UserProfile me) {
    if (_prefilled) return;
    _prefilled = true;
    _nid.text = me.nidNumber ?? '';
    _uploadedUrl = me.nidImageUrl;
  }

  Future<void> _pickImage(UserProfile me) async {
    if (_uploading) return;
    final file = await CloudinaryService.pickFromGallery();
    if (file == null || !mounted) return;
    setState(() {
      _pickedImage = file;
      _uploading = true;
    });
    try {
      final url = await ref
          .read(cloudinaryServiceProvider)
          .uploadAvatar(file, uid: me.uid);
      if (!mounted) return;
      setState(() => _uploadedUrl = url);
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('আপলোড ব্যর্থ: $e', 'Upload failed: $e'))),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _submit(UserProfile me) async {
    if (_uploadedUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(tr('অনুগ্রহ করে NID কার্ডের ছবি যোগ করুন',
                'Please add a photo of your NID card'))),
      );
      return;
    }
    if (_nid.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('NID নম্বর দিন', 'Enter NID number'))),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      // Always store the NID in Latin digits server-side so admin
      // search + comparison stay locale-agnostic, even if the user
      // typed the number while Bangla was active.
      final updated = me.copyWith(
        nidNumber: Bn.toLatin(_nid.text).trim(),
        nidImageUrl: _uploadedUrl,
        nidVerified: false,
      );
      await ref.read(authRepositoryProvider).updateProfile(updated);

      // Fan-out a "verify this NID" notification to every admin,
      // deep-linking to the user detail screen where the approve /
      // revoke buttons live. Wrapped in try/catch so a transient FCM
      // hiccup doesn't undo a successful profile write.
      try {
        final adminUids = await ref
            .read(userRepositoryProvider)
            .fetchAdminUids();
        debugPrint(
            '[nid_verification] fanning out to ${adminUids.length} admin(s): $adminUids');
        if (adminUids.isEmpty) {
          debugPrint(
              '[nid_verification] no admins found — check /users where role == admin');
        }
        final notifService = ref.read(notificationServiceProvider);
        for (final adminUid in adminUids) {
          await notifService.push(
            userId: adminUid,
            title: tr(
              'NID যাচাইয়ের অনুরোধ',
              'NID verification request',
            ),
            body: tr(
              '${me.name} NID কার্ড জমা দিয়েছেন। পর্যালোচনা করুন।',
              '${me.name} submitted their NID. Please review.',
            ),
            type: AppNotificationType.priceAlert,
            route: '/admin/users/${me.uid}',
          );
          debugPrint('[nid_verification] notified admin $adminUid');
        }
      } on Object catch (e, st) {
        debugPrint('[nid_verification] admin notify failed: $e\n$st');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr('NID যাচাইকরণের জন্য জমা দেওয়া হয়েছে',
              'Submitted for NID verification')),
        ),
      );
      if (context.canPop()) context.pop();
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(currentUserProvider);
    final me = async.valueOrNull;
    if (me == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    _prefill(me);

    final status = me.nidStatus;
    // When already verified, we keep the form read-only until the user
    // explicitly taps "পরিবর্তন করুন" — this avoids accidentally flipping
    // a verified account back to pending.
    final readOnly = status == NidStatus.verified && !_allowEdit;

    return AppScaffold(
      title: tr('NID যাচাইকরণ', 'NID verification'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusBanner(status: status),
          if (_pickedImage != null || me.nidImageUrl != null) ...[
            const SizedBox(height: 16),
            Text(
              tr('বর্তমান NID ছবি', 'Current NID image'),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _pickedImage != null
                  ? PickedImage(
                      file: _pickedImage!,
                      height: 200,
                      width: double.infinity,
                    )
                  : CachedNetworkImage(
                      imageUrl: me.nidImageUrl!,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        height: 200,
                        color: AppColors.border,
                        alignment: Alignment.center,
                        child:
                            const CircularProgressIndicator(strokeWidth: 2),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        height: 200,
                        color: AppColors.border,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            tr('NID নম্বর', 'NID number'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nid,
            readOnly: readOnly,
            keyboardType: TextInputType.number,
            inputFormatters: LocaleDigitFormatter.list,
            decoration: InputDecoration(
              labelText: S.nidNumber,
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            tr('NID কার্ডের ছবি', 'NID card image'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _ImagePickerCard(
            url: _uploadedUrl,
            uploading: _uploading,
            disabled: readOnly,
            onTap: () => _pickImage(me),
          ),
          const SizedBox(height: 24),
          if (status == NidStatus.verified && !_allowEdit)
            OrganicButton(
              onPressed: () => setState(() => _allowEdit = true),
              icon: Icons.edit,
              label: tr('পরিবর্তন করুন', 'Change'),
              variant: OrganicButtonVariant.secondary,
              size: OrganicButtonSize.large,
              fullWidth: true,
            )
          else
            OrganicButton(
              label: tr('জমা দিন', 'Submit'),
              icon: Icons.upload_outlined,
              size: OrganicButtonSize.large,
              fullWidth: true,
              loading: _saving,
              onPressed: () => _submit(me),
            ),
          const SizedBox(height: 8),
          OrganicButton(
            onPressed: (_saving || _uploading)
                ? null
                : () {
                    if (context.canPop()) context.pop();
                  },
            label: S.cancel,
            variant: OrganicButtonVariant.ghost,
            fullWidth: true,
          ),
        ],
      ),
    );
  }
}

/// Top banner mirroring the current NID status — colour + icon + copy
/// change with the derived `NidStatus`.
class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});
  final NidStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon, title, subtitle) = switch (status) {
      NidStatus.verified => (
          AppColors.accentBg,
          AppColors.accent,
          Icons.verified,
          tr('যাচাইকৃত ✓', 'Verified ✓'),
          tr('আপনার NID যাচাই করা হয়েছে।', 'Your NID has been verified.'),
        ),
      NidStatus.pending => (
          const Color(0xFFFFF4E0),
          const Color(0xFFB8780C),
          Icons.hourglass_top,
          tr('পর্যালোচনাধীন', 'Under review'),
          tr('অ্যাডমিন পর্যালোচনার অপেক্ষায় রয়েছে।',
              'Waiting for admin review.'),
        ),
      NidStatus.notSubmitted => (
          AppColors.surface,
          AppColors.textSecondary,
          Icons.info_outline,
          tr('জমা দেওয়া হয়নি', 'Not submitted'),
          tr('NID কার্ডের ছবি ও নম্বর জমা দিন।',
              'Submit a photo of your NID card and the number.'),
        ),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dotted-border card that either shows the uploaded NID image or the
/// "NID কার্ডের ছবি যোগ করুন" placeholder.
class _ImagePickerCard extends StatelessWidget {
  const _ImagePickerCard({
    required this.url,
    required this.uploading,
    required this.disabled,
    required this.onTap,
  });

  final String? url;
  final bool uploading;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.border,
            width: 1.5,
          ),
          image: url != null
              ? DecorationImage(
                  image: NetworkImage(url!),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: uploading
            ? const CircularProgressIndicator()
            : url == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_a_photo_outlined,
                          size: 40, color: AppColors.accent),
                      const SizedBox(height: 8),
                      Text(
                        tr('NID কার্ডের ছবি যোগ করুন', 'Add NID card image'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  )
                : disabled
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          margin: const EdgeInsets.all(10),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.camera_alt,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 4),
                              Text(
                                tr('পরিবর্তন', 'Change'),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
      ),
    );
  }
}
