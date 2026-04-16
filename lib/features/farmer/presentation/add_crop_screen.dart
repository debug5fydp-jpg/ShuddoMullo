import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../data/models/crop.dart';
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

  @override
  void dispose() {
    _name.dispose();
    _variety.dispose();
    _land.dispose();
    _yield.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final me = ref.read(currentUserProvider).valueOrNull;
    if (me == null) return;
    setState(() => _saving = true);
    try {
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
      );
      await ref.read(cropRepositoryProvider).create(crop);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ফসল যোগ করা হয়েছে')),
      );
      context.go('/farmer');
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
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(S.save),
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
