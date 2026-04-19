import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/l10n/app_locale.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/verification_required_banner.dart';
import '../../../data/models/trip.dart';
import '../../../data/services/providers.dart';
import '../providers/trip_providers.dart';

/// Create / edit form for a buyer trip. Passing [existing] switches the
/// screen into edit mode — the fields are pre-populated, the save button
/// updates instead of creating, and a delete action is exposed.
class AddTripScreen extends ConsumerStatefulWidget {
  const AddTripScreen({super.key, this.existing});

  final Trip? existing;

  @override
  ConsumerState<AddTripScreen> createState() => _AddTripScreenState();
}

class _AddTripScreenState extends ConsumerState<AddTripScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _regions;
  late final TextEditingController _cropNames;
  late final TextEditingController _budget;
  late final TextEditingController _notes;
  late DateTime _date;
  late TripStatus _status;
  bool _saving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    _title = TextEditingController(text: t?.title ?? '');
    _regions = TextEditingController(text: t?.regions.join(', ') ?? '');
    _cropNames =
        TextEditingController(text: t?.plannedCropNames.join(', ') ?? '');
    _budget = TextEditingController(
      text: t != null ? t.budget.toStringAsFixed(0) : '',
    );
    _notes = TextEditingController(text: t?.notes ?? '');
    _date = t?.date ?? DateTime.now();
    _status = t?.status ?? TripStatus.planned;
  }

  @override
  void dispose() {
    _title.dispose();
    _regions.dispose();
    _cropNames.dispose();
    _budget.dispose();
    _notes.dispose();
    super.dispose();
  }

  List<String> _splitCsv(String input) => input
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    if (!isFullyVerified(me)) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(tripRepositoryProvider);
      final budget = double.tryParse(_budget.text.trim()) ?? 0;
      if (_isEditing) {
        final updated = widget.existing!.copyWith(
          title: _title.text.trim(),
          date: _date,
          regions: _splitCsv(_regions.text),
          plannedCropNames: _splitCsv(_cropNames.text),
          budget: budget,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          status: _status,
        );
        await repo.update(updated);
      } else {
        final trip = Trip(
          id: '',
          buyerId: me.uid,
          title: _title.text.trim(),
          date: _date,
          regions: _splitCsv(_regions.text),
          plannedCropNames: _splitCsv(_cropNames.text),
          budget: budget,
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          status: _status,
          createdAt: DateTime.now(),
        );
        await repo.create(trip);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing
              ? tr('ট্রিপ আপডেট করা হয়েছে', 'Trip updated')
              : tr('নতুন ট্রিপ তৈরি হয়েছে', 'New trip created')),
        ),
      );
      // Return to whatever pushed this form (usually the trips list)
      // instead of replacing the stack with /buyer/trips.
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/buyer/trips');
      }
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${tr('ত্রুটি', 'Error')}: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (!_isEditing) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('ট্রিপ মুছবেন?', 'Delete trip?')),
        content: Text(tr(
          'এই ট্রিপটি মুছে ফেলা হবে। এটি পূর্বাবস্থায় ফেরানো যাবে না।',
          'This trip will be deleted. This cannot be undone.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(S.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(S.delete,
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _saving = true);
    try {
      await ref.read(tripRepositoryProvider).delete(widget.existing!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('ট্রিপ মুছে ফেলা হয়েছে', 'Trip deleted'))),
      );
      // Return to whatever pushed this form (usually the trips list)
      // instead of replacing the stack with /buyer/trips.
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/buyer/trips');
      }
    } on Object catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${tr('ত্রুটি', 'Error')}: $e')),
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
      title: _isEditing
          ? tr('ট্রিপ সম্পাদনা', 'Edit trip')
          : tr('নতুন ট্রিপ', 'New trip'),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VerificationRequiredBanner(),
            _field(
              controller: _title,
              label: tr('ট্রিপের নাম', 'Trip name'),
              icon: Icons.title,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? tr('প্রয়োজনীয়', 'Required')
                  : null,
            ),
            _DateTile(date: _date, onTap: _pickDate),
            const SizedBox(height: 14),
            _field(
              controller: _regions,
              label: tr('এলাকা (কমা দিয়ে আলাদা করুন)',
                  'Areas (separate with commas)'),
              icon: Icons.location_on_outlined,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? tr('অন্তত একটি এলাকা দিন', 'Enter at least one area')
                  : null,
            ),
            _field(
              controller: _cropNames,
              label: tr('পরিকল্পিত ফসল (কমা দিয়ে আলাদা করুন)',
                  'Planned crops (separate with commas)'),
              icon: Icons.grass,
            ),
            _field(
              controller: _budget,
              label: tr('বাজেট (টাকা)', 'Budget (BDT)'),
              icon: Icons.account_balance_wallet_outlined,
              keyboard: TextInputType.number,
              validator: (v) {
                final n = double.tryParse((v ?? '').trim());
                if (n == null || n < 0) {
                  return tr('বৈধ সংখ্যা দিন', 'Enter a valid number');
                }
                return null;
              },
            ),
            _field(
              controller: _notes,
              label: tr('নোট (ঐচ্ছিক)', 'Notes (optional)'),
              icon: Icons.sticky_note_2_outlined,
              maxLines: 3,
            ),
            if (_isEditing) _StatusPicker(
              value: _status,
              onChanged: (s) => setState(() => _status = s),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: (!verified || _saving) ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.textOnPrimary,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(_isEditing
                      ? S.save
                      : tr('ট্রিপ তৈরি করুন', 'Create trip')),
            ),
            if (_isEditing) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.error),
                label: Text(
                  S.delete,
                  style: TextStyle(color: AppColors.error),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboard,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
        ),
        validator: validator,
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined,
                color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('তারিখ', 'Date'),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    formatDateBn(date),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

class _StatusPicker extends StatelessWidget {
  const _StatusPicker({required this.value, required this.onChanged});

  final TripStatus value;
  final ValueChanged<TripStatus> onChanged;

  // Getter (not `static const`) so the status labels pick up the app's
  // current locale when the user flips the language switcher.
  static Map<TripStatus, String> get _labels => {
        TripStatus.planned: tr('পরিকল্পিত', 'Planned'),
        TripStatus.inProgress: S.running,
        TripStatus.completed: S.completed,
      };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('অবস্থা', 'Status'),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in TripStatus.values)
                ChoiceChip(
                  label: Text(
                    _labels[s]!,
                    style: TextStyle(
                      color: value == s
                          ? Colors.white
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  selected: value == s,
                  // Full-weight accent green for the picked state so the
                  // selection reads clearly against the unpicked chips,
                  // which keep the default neutral surface.
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.surface,
                  checkmarkColor: Colors.white,
                  side: BorderSide(
                    color: value == s ? AppColors.accent : AppColors.border,
                    width: value == s ? 1.5 : 1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  onSelected: (_) => onChanged(s),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
