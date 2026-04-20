import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/verification_required_banner.dart';
import '../../../data/models/crop.dart';
import '../../../data/models/notification_item.dart';
import '../../../data/services/cloudinary_service.dart';
import '../../../data/services/providers.dart';

/// Form to create a new crop. The farmer fills in name, variety, land
/// acreage, expected yield, and location — costs are entered separately
/// from the dashboard.
class AddCropScreen extends ConsumerStatefulWidget {
  const AddCropScreen({super.key});

  @override
  ConsumerState<AddCropScreen> createState() => _AddCropScreenState();
}

class _AddCropScreenState extends ConsumerState<AddCropScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _variety = TextEditingController();
  final _land = TextEditingController();
  final _yield = TextEditingController();
  final _location = TextEditingController();
  bool _saving = false;
  XFile? _pickedImage;

  @override
  void dispose() {
    _name.dispose();
    _variety.dispose();
    _land.dispose();
    _yield.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await CloudinaryService.pickFromGallery();
    if (file != null && mounted) {
      setState(() => _pickedImage = file);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    // Defence-in-depth — the banner also disables the submit button, but
    // guard the handler too in case someone bypasses via a stale
    // currentUserProvider snapshot.
    if (!isFullyVerified(me)) return;
    setState(() => _saving = true);
    try {
      // Upload the picked photo first so the crop doc gets written with
      // its final imageUrl. If upload fails, we surface the error and
      // abort — no half-saved crop without its photo.
      String? imageUrl;
      if (_pickedImage != null) {
        imageUrl = await ref
            .read(cloudinaryServiceProvider)
            .uploadCropPhoto(_pickedImage!, farmerId: me.uid);
      }

      final expectedYield = double.parse(_yield.text.trim());
      final crop = Crop(
        id: '',
        farmerId: me.uid,
        cropName: _name.text.trim(),
        variety: _variety.text.trim(),
        landAcres: double.parse(_land.text.trim()),
        expectedYieldKg: expectedYield,
        quantityKg: expectedYield,
        location: _location.text.trim().isEmpty
            ? me.village
            : _location.text.trim(),
        createdAt: DateTime.now(),
        imageUrl: imageUrl,
      );
      final newCropId =
          await ref.read(cropRepositoryProvider).create(crop);

      // Fan-out a "set market price" notification to every admin so one
      // of them can stamp today's bajar mulyo onto the listing before
      // the farmer adds their cost breakdown. Wrapped in a try/catch so
      // a single FCM hiccup doesn't roll back the crop create — the
      // farmer already sees a successful save.
      try {
        final adminUids = await ref
            .read(userRepositoryProvider)
            .fetchAdminUids();
        final notifService = ref.read(notificationServiceProvider);
        for (final adminUid in adminUids) {
          await notifService.push(
            userId: adminUid,
            title: tr(
              'নতুন ফসল — বাজার মূল্য সেট করুন',
              'New crop — set market price',
            ),
            body: tr(
              '${me.name} "${crop.cropName}" যোগ করেছেন। আজকের বাজার মূল্য সেট করুন।',
              '${me.name} added "${crop.cropName}". Please set today\'s market price.',
            ),
            type: AppNotificationType.priceAlert,
            route: '/admin/listings/$newCropId',
          );
        }
      } on Object catch (e) {
        debugPrint('[add_crop] admin notify failed: $e');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(tr(
            'ফসল যোগ হয়েছে — অ্যাডমিন বাজার মূল্য সেট করলে খরচ লিখুন',
            "Crop added — add your costs once an admin sets the market price",
          )),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/farmer');
      }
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
    final verified =
        isFullyVerified(ref.watch(currentUserProvider).valueOrNull);
    return AppScaffold(
      title: S.addCrop,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VerificationRequiredBanner(),
            _ImagePickerTile(
              image: _pickedImage,
              onPick: _pickImage,
              onClear: () => setState(() => _pickedImage = null),
            ),
            const SizedBox(height: 14),
            _field(_name, S.cropName, Icons.grass, V.required),
            _field(_variety, S.variety, Icons.category_outlined, V.required),
            _field(_land, S.landSize, Icons.square_foot, V.positiveNum,
                keyboard: TextInputType.number),
            _field(
                _yield, S.expectedYieldKg, Icons.scale, V.positiveNum,
                keyboard: TextInputType.number),
            _field(_location, S.location, Icons.location_on_outlined, null),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: (!verified || _saving) ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(S.save),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?)? validator, {
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
        ),
        validator: validator,
      ),
    );
  }
}

class _ImagePickerTile extends StatelessWidget {
  const _ImagePickerTile({
    required this.image,
    required this.onPick,
    required this.onClear,
  });

  final XFile? image;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          image: image != null
              ? DecorationImage(
                  image: FileImage(File(image!.path)),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: image == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_a_photo_outlined,
                      size: 36, color: AppColors.accent),
                  const SizedBox(height: 8),
                  Text(
                    tr('ফসলের ছবি যোগ করুন', 'Add crop photo'),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              )
            : Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Material(
                    color: Colors.black54,
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: onClear,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
