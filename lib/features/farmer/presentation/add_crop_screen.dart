import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  LandUnit _landUnit = LandUnit.shotok;
  bool _saving = false;
  XFile? _pickedImage;

  // Local draft persistence. SharedPreferences is keyed by the signed-in
  // uid so two farmers sharing a device can't see each other's drafts.
  // `_draftRestored` flips to true once _loadDraft has run so the restore
  // banner only appears when there was actually a draft on disk.
  Timer? _draftDebounce;
  bool _draftRestored = false;
  String? _draftKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDraft());
    for (final c in [_name, _variety, _land, _yield, _location]) {
      c.addListener(_scheduleDraftSave);
    }
  }

  @override
  void dispose() {
    _draftDebounce?.cancel();
    _name.dispose();
    _variety.dispose();
    _land.dispose();
    _yield.dispose();
    _location.dispose();
    super.dispose();
  }

  // ── Draft persistence ────────────────────────────────────────────────

  String _keyFor(String uid) => 'add_crop_draft_v1::$uid';

  Future<void> _loadDraft() async {
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    _draftKey = _keyFor(me.uid);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftKey!);
    if (raw == null || raw.isEmpty) return;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _name.text = (map['name'] as String?) ?? '';
        _variety.text = (map['variety'] as String?) ?? '';
        _land.text = (map['land'] as String?) ?? '';
        _landUnit = LandUnit.values.firstWhere(
          (u) => u.name == map['landUnit'],
          orElse: () => LandUnit.shotok,
        );
        _yield.text = (map['yield'] as String?) ?? '';
        _location.text = (map['location'] as String?) ?? '';
        _draftRestored = true;
      });
    } on Object catch (e) {
      debugPrint('[add_crop] failed to parse draft: $e');
    }
  }

  void _scheduleDraftSave() {
    // Debounce so we don't thrash SharedPreferences on every keystroke.
    _draftDebounce?.cancel();
    _draftDebounce = Timer(const Duration(milliseconds: 400), _persistDraft);
  }

  Future<void> _persistDraft() async {
    final key = _draftKey;
    if (key == null) return;
    final payload = {
      'name': _name.text,
      'variety': _variety.text,
      'land': _land.text,
      'landUnit': _landUnit.name,
      'yield': _yield.text,
      'location': _location.text,
    };
    // Skip writes when the whole form is empty — avoids keeping a stale
    // empty blob on disk after _clearDraft.
    final anyFilled = payload.values.whereType<String>().any(
      (v) => v.trim().isNotEmpty,
    );
    final prefs = await SharedPreferences.getInstance();
    if (!anyFilled) {
      await prefs.remove(key);
      return;
    }
    await prefs.setString(key, jsonEncode(payload));
  }

  Future<void> _clearDraft() async {
    final key = _draftKey;
    if (key == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
    if (mounted) setState(() => _draftRestored = false);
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
    if (!isFullyVerified(me)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'ফসল সংরক্ষণ করতে আগে NID তথ্য পূরণ ও যাচাই করুন',
              'Please fill and verify your NID before saving a crop',
            ),
          ),
        ),
      );
      return;
    }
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

      final expectedYield = Bn.parseDouble(_yield.text)!;
      final landValue = Bn.parseDouble(_land.text)!;
      // Snapshot the active global platform margin so this listing
      // launches with whatever rate the admin has set today. Future
      // global changes will fan out via the dashboard's batch write;
      // this initial read just makes sure brand-new listings don't
      // miss it on launch.
      final globalMargin = await ref
          .read(platformConfigRepositoryProvider)
          .fetchPlatformMargin();
      final crop = Crop(
        id: '',
        farmerId: me.uid,
        cropName: _name.text.trim(),
        variety: _variety.text.trim(),
        landAcres: _landUnit.toAcres(landValue),
        expectedYieldKg: expectedYield,
        quantityKg: expectedYield,
        location: _location.text.trim().isEmpty
            ? me.village
            : _location.text.trim(),
        createdAt: DateTime.now(),
        platformMarginPercent: globalMargin,
        imageUrl: imageUrl,
      );
      final newCropId = await ref.read(cropRepositoryProvider).create(crop);

      // Crop is committed — drop the local draft so re-entering the form
      // starts blank next time.
      await _clearDraft();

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
          content: Text(
            tr(
              'ফসল যোগ হয়েছে — অ্যাডমিন বাজার মূল্য সেট করলে খরচ লিখুন',
              "Crop added — add your costs once an admin sets the market price",
            ),
          ),
        ),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/farmer');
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
      title: S.addCrop,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VerificationRequiredBanner(),
            if (_draftRestored)
              _DraftRestoredBanner(
                onClear: () async {
                  _name.clear();
                  _variety.clear();
                  _land.clear();
                  _yield.clear();
                  _location.clear();
                  setState(() => _landUnit = LandUnit.shotok);
                  await _clearDraft();
                },
              ),
            _ImagePickerTile(
              image: _pickedImage,
              onPick: _pickImage,
              onClear: () => setState(() => _pickedImage = null),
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
                _scheduleDraftSave();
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
              label: S.save,
              icon: Icons.check,
              size: OrganicButtonSize.large,
              fullWidth: true,
              loading: _saving,
              onPressed: _save,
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
                  image: pickedImageProvider(image!),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: image == null
            ? Column(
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

/// Small cream banner shown at the top of the add-crop form when a draft
/// was restored from local storage. Tapping the "Clear" chip empties the
/// form fields and deletes the saved draft so the farmer can start over.
class _DraftRestoredBanner extends StatelessWidget {
  const _DraftRestoredBanner({required this.onClear});
  final Future<void> Function() onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accentLight),
      ),
      child: Row(
        children: [
          const Icon(Icons.edit_note, color: AppColors.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr(
                'আগে লেখা ড্রাফট দেখানো হয়েছে',
                'Your saved draft has been restored',
              ),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: () async => onClear(),
            child: Text(
              tr('পরিষ্কার করুন', 'Clear'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
