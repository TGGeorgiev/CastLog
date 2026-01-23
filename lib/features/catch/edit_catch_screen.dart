import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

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

  double? _parseKg(String raw) {
    final s = raw.trim().replaceAll(',', '.');
    if (s.isEmpty) return null;
    return double.tryParse(s);
  }

  int? _parseCm(String raw) {
    final s = raw.trim().replaceAll(',', '.');
    if (s.isEmpty) return null;
    final v = double.tryParse(s);
    if (v == null) return null;
    return v.round();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context)!;

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);

    try {
      final weight = _parseKg(_weightCtrl.text);
      final length = _parseCm(_lengthCtrl.text);

      await widget.catchRef.update({
        'species': _speciesCtrl.text.trim().isEmpty
            ? null
            : _speciesCtrl.text.trim(),
        'weightKg': weight,
        'lengthCm': length,
        'water': _waterCtrl.text.trim().isEmpty ? null : _waterCtrl.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.updateFailed(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.editCatchTitle),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _speciesCtrl,
                decoration: InputDecoration(
                  labelText: l10n.speciesLabel,
                  hintText: l10n.speciesHint,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.requiredField : null,
              ),
              TextFormField(
                controller: _weightCtrl,
                decoration: InputDecoration(
                  labelText: l10n.weightLabel,
                  suffixText: l10n.kgUnit,
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  final val = _parseKg(v ?? '');
                  if (val == null || val <= 0) return l10n.enterValidWeight;
                  return null;
                },
              ),
              TextFormField(
                controller: _lengthCtrl,
                decoration: InputDecoration(
                  labelText: l10n.lengthLabel,
                  suffixText: l10n.cmUnit,
                  hintText: l10n.optional,
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              TextFormField(
                controller: _waterCtrl,
                decoration: InputDecoration(
                  labelText: l10n.waterLabel,
                  hintText: l10n.optional,
                ),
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
                    : Text(l10n.saveChanges),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
