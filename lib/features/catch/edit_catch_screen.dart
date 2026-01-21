import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class EditCatchScreen extends StatefulWidget {
  const EditCatchScreen({
    super.key,
    required this.catchRef,
    required this.initialData,
  });

  final DocumentReference<Map<String, dynamic>> catchRef;
  final Map<String, dynamic> initialData;

  @override
  State<EditCatchScreen> createState() => _EditCatchScreenState();
}

class _EditCatchScreenState extends State<EditCatchScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _speciesCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _waterCtrl;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData;

    _speciesCtrl = TextEditingController(text: (d['species'] ?? '').toString());
    _waterCtrl = TextEditingController(text: (d['water'] ?? '').toString());

    final weight = d['weightKg'];
    _weightCtrl = TextEditingController(
      text: (weight is num) ? weight.toString() : '',
    );

    final length = d['lengthCm'];
    _lengthCtrl = TextEditingController(
      text: (length is num) ? length.toString() : '',
    );
  }

  @override
  void dispose() {
    _speciesCtrl.dispose();
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _waterCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final weight = double.parse(_weightCtrl.text);
      final length = double.tryParse(_lengthCtrl.text);

      await widget.catchRef.update({
        'species': _speciesCtrl.text.trim(),
        'weightKg': weight,
        'lengthCm': length,
        'water': _waterCtrl.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Catch'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _speciesCtrl,
                decoration: const InputDecoration(labelText: 'Fish species'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              TextFormField(
                controller: _weightCtrl,
                decoration: const InputDecoration(labelText: 'Weight (kg)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final val = double.tryParse(v ?? '');
                  if (val == null || val <= 0) return 'Enter valid weight';
                  return null;
                },
              ),
              TextFormField(
                controller: _lengthCtrl,
                decoration: const InputDecoration(labelText: 'Length (cm)'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              TextFormField(
                controller: _waterCtrl,
                decoration: const InputDecoration(labelText: 'Lake / River'),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
