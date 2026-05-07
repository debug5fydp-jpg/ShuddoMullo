import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/bn_numerals.dart';
import '../../../core/utils/land_units.dart';
import '../../../core/utils/locale_digit_formatter.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/organic_button.dart';
import '../../../core/widgets/picked_image.dart';
import '../../../data/models/crop.dart';
import '../../../data/services/cloudinary_service.dart';
import '../../../data/services/providers.dart';

/// Edit an existing crop: photo + core metadata. Mirrors [AddCropScreen]
/// visually but loads the crop by id on init, prefills the fields, and
/// pushes an update instead of creating a new doc.
///
/// Note: the model's [Crop.copyWith] doesn't cover the text fields we edit
/// here (cropName/variety/landAcres/expectedYieldKg/location), and its
/// imageUrl uses a non-nullable `??` fallback — so we re-construct the Crop
/// directly in [_save] to support setting imageUrl back to null.
class EditCropScreen extends ConsumerStatefulWidget {
  const EditCropScreen({super.key, required this.cropId});

  final String cropId;

  @override
  ConsumerState<EditCropScreen> createState() => _EditCropScreenState();
}

class _EditCropScreenState extends ConsumerState<EditCropScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _variety = TextEditingController();
  final _land = TextEditingController();
  final _yield = TextEditingController();
  final _location = TextEditingController();
  LandUnit _landUnit = LandUnit.shotok;

  Crop? _crop;
  bool _loading = true;
  bool _saving = false;
  String? _loadError;

  // Local image state. When [_pickedImage] is set, it's a freshly picked
  // file that hasn't been uploaded yet. [_imageUrl] holds the persisted URL
  // — explicit null means "remove the photo on save".
  XFile? _pickedImage;
  String? _imageUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final crop = await ref.read(cropRepositoryProvider).fetch(widget.cropId);
      if (!mounted) return;
      if (crop == null) {
        setState(() {
          _loading = false;
          _loadError = tr('ফসল খুঁজে পাওয়া যায়নি', 'Crop not found');
        });
        return;
      }
      String numLocalised(num n) {
        final s = n.toString();
        return AppLocale.current == AppLocale.bn ? Bn.d(s) : s;
      }

      _name.text = crop.cropName;
      _variety.text = crop.variety;
      _land.text = crop.landAcres == 0
          ? ''
          : numLocalised(LandUnit.shotok.fromAcres(crop.landAcres));
      _yield.text = crop.expectedYieldKg == 0
          ? ''
          : numLocalised(crop.expectedYieldKg);
      _location.text = crop.location;
      setState(() {
        _crop = crop;
        _imageUrl = crop.imageUrl;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = tr('ত্রুটি: $e', 'Error: $e');
      });
    }
  }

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

  void _clearImage() {
    setState(() {
      _pickedImage = null;
      _imageUrl = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final crop = _crop;
    if (crop == null) return;
    setState(() => _saving = true);
    try {
      // If the farmer picked a new file, upload it first. Otherwise keep
      // the existing URL (or null if they explicitly cleared it).
      String? finalImageUrl = _imageUrl;
      if (_pickedImage != null) {
        finalImageUrl = await ref
            .read(cloudinaryServiceProvider)
            .uploadCropPhoto(_pickedImage!, farmerId: crop.farmerId);
      }

      final expectedYield = Bn.parseDouble(_yield.text)!;
      final landValue = Bn.parseDouble(_land.text)!;
      final updated = Crop(
        id: crop.id,
        farmerId: crop.farmerId,
        cropName: _name.text.trim(),
        variety: _variety.text.trim(),
        landAcres: _landUnit.toAcres(landValue),
        expectedYieldKg: expectedYield,
        // Preserve the current quantity on edit — editing expected yield
        // shouldn't silently change how much is on the marketplace.
        quantityKg: crop.quantityKg,
        location: _location.text.trim().isEmpty
            ? crop.location
            : _location.text.trim(),
        createdAt: crop.createdAt,
        status: crop.status,
        costPerKg: crop.costPerKg,
        listedPricePerKg: crop.listedPricePerKg,
        fairPriceLow: crop.fairPriceLow,
        fairPriceHigh: crop.fairPriceHigh,
        marketPrice: crop.marketPrice,
        qualityLabel: crop.qualityLabel,
        imageUrl: finalImageUrl,
      );
      await ref.read(cropRepositoryProvider).update(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ফসল আপডেট করা হয়েছে', 'Crop updated'))),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/farmer/crops');
      }
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('ত্রুটি: $e', 'Error: $e'))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: tr('ফসল সম্পাদনা', 'Edit crop'),
      child: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            _loadError!,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
      );
    }
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _EditImageTile(
            pickedImage: _pickedImage,
            imageUrl: _imageUrl,
            onPick: _pickImage,
            onClear: _clearImage,
          ),
          const SizedBox(height: 14),
          _field(_name, S.cropName, Icons.grass, V.required),
          _field(_variety, S.variety, Icons.category_outlined, V.required),
          _LandField(
            controller: _land,
            unit: _landUnit,
            onUnitChanged: (unit) {
              if (unit == null) return;
              final current = Bn.parseDouble(_land.text);
              if (current != null) {
                final acres = _landUnit.toAcres(current);
                _land.text = _formatLandValue(unit.fromAcres(acres));
              }
              setState(() => _landUnit = unit);
            },
          ),
          _field(
            _yield,
            S.expectedYieldKg,
            Icons.scale,
            V.positiveNum,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
          ),
          _field(_location, S.location, Icons.location_on_outlined, null),
          const SizedBox(height: 12),
          OrganicButton(
            label: tr('সংরক্ষণ করুন', 'Save'),
            icon: Icons.check,
            size: OrganicButtonSize.large,
            fullWidth: true,
            loading: _saving,
            onPressed: _save,
          ),
          const SizedBox(height: 12),
          // History shortcut — routes to the crop-history screen where the
          // farmer can scrub through every cost entry and the resulting
          // fair-price snapshots. Sits visually below the primary Save CTA.
          OrganicButton(
            onPressed: _saving
                ? null
                : () => context.push('/farmer/crop/${widget.cropId}/history'),
            icon: Icons.history,
            label: tr('ইতিহাস দেখুন', 'View history'),
            variant: OrganicButtonVariant.secondary,
            fullWidth: true,
          ),
        ],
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
        inputFormatters: keyboard == null ? null : LocaleDigitFormatter.list,
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        validator: validator,
      ),
    );
  }
}

String _formatLandValue(double value) {
  final rounded = value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return AppLocale.current == AppLocale.bn ? Bn.d(rounded) : rounded;
}

class _LandField extends StatelessWidget {
  const _LandField({
    required this.controller,
    required this.unit,
    required this.onUnitChanged,
  });

  final TextEditingController controller;
  final LandUnit unit;
  final ValueChanged<LandUnit?> onUnitChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: LocaleDigitFormatter.list,
              decoration: InputDecoration(
                labelText: S.landSize,
                prefixIcon: const Icon(Icons.square_foot),
              ),
              validator: V.positiveNum,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 128,
            child: DropdownButtonFormField<LandUnit>(
              initialValue: unit,
              decoration: InputDecoration(labelText: tr('একক', 'Unit')),
              items: [
                for (final u in LandUnit.values)
                  DropdownMenuItem(value: u, child: Text(u.label)),
              ],
              onChanged: onUnitChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// Image tile for the edit flow. Handles three states:
///   1. A freshly-picked local file (shown via FileImage).
///   2. A persisted remote URL (shown via CachedNetworkImage).
///   3. Empty — shows the "add photo" prompt.
///
/// Named `_EditImageTile` to avoid colliding with `_ImagePickerTile` in
/// [AddCropScreen] if these ever get unified.
class _EditImageTile extends StatelessWidget {
  const _EditImageTile({
    required this.pickedImage,
    required this.imageUrl,
    required this.onPick,
    required this.onClear,
  });

  final XFile? pickedImage;
  final String? imageUrl;
  final VoidCallback onPick;
  final VoidCallback onClear;

  bool get _hasImage => pickedImage != null || imageUrl != null;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: _buildContent(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OrganicButton(
                onPressed: onPick,
                icon: Icons.photo_camera_outlined,
                label: tr('ছবি পরিবর্তন করুন', 'Change photo'),
                variant: OrganicButtonVariant.secondary,
                size: OrganicButtonSize.small,
                fullWidth: true,
              ),
            ),
            if (_hasImage) ...[
              const SizedBox(width: 8),
              TextButton(
                onPressed: onClear,
                child: Text(
                  tr('ছবি মুছুন', 'Remove photo'),
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildContent() {
    if (pickedImage != null) {
      return PickedImage(
        file: pickedImage!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    if (imageUrl != null) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, __) =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        errorWidget: (_, __, ___) => const Icon(
          Icons.broken_image_outlined,
          size: 36,
          color: AppColors.textMuted,
        ),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.add_a_photo_outlined,
          size: 36,
          color: AppColors.accent,
        ),
        const SizedBox(height: 8),
        Text(
          tr('ফসলের ছবি যোগ করুন', 'Add crop photo'),
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
