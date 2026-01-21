import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'camera_capture_screen.dart';
import 'upload_queue_service.dart';

class AddCatchScreen extends StatefulWidget {
  const AddCatchScreen({
    super.key,
    this.catchRef,
    this.initialData,
    this.imagePath,
  });

  final DocumentReference<Map<String, dynamic>>? catchRef;
  final Map<String, dynamic>? initialData;
  final String? imagePath;

  bool get isEdit => catchRef != null;

  @override
  State<AddCatchScreen> createState() => _AddCatchScreenState();
}

class _AddCatchScreenState extends State<AddCatchScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _speciesCtrl;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _locationCtrl;

  final _speciesFocus = FocusNode();
  final _weightFocus = FocusNode();
  final _lengthFocus = FocusNode();
  final _locationFocus = FocusNode();

  DateTime? _caughtDate;

  bool _saving = false;
  String? _status;

  String? _localImagePath; // chosen/retaken in this session
  String? _existingPhotoUrl;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData ?? const <String, dynamic>{};

    _speciesCtrl = TextEditingController(text: (d['species'] ?? '').toString());
    _locationCtrl =
        TextEditingController(text: (d['location'] ?? '').toString());

    final weight = d['weightKg'];
    _weightCtrl =
        TextEditingController(text: (weight is num) ? weight.toString() : '');

    final length = d['lengthCm'];
    _lengthCtrl =
        TextEditingController(text: (length is num) ? length.toString() : '');

    final photoUrl = d['photoUrl'];
    if (photoUrl is String && photoUrl.isNotEmpty) {
      _existingPhotoUrl = photoUrl;
    }

    if (widget.imagePath != null && widget.imagePath!.isNotEmpty) {
      _localImagePath = widget.imagePath;
    }

    final caughtAt = d['caughtAt'];
    if (caughtAt is Timestamp) {
      final dt = caughtAt.toDate();
      _caughtDate = DateTime(dt.year, dt.month, dt.day);
    } else {
      final now = DateTime.now();
      _caughtDate = DateTime(now.year, now.month, now.day);
    }
  }

  @override
  void dispose() {
    _speciesCtrl.dispose();
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _locationCtrl.dispose();

    _speciesFocus.dispose();
    _weightFocus.dispose();
    _lengthFocus.dispose();
    _locationFocus.dispose();

    super.dispose();
  }

  void _setStatus(String? s) {
    if (!mounted) return;
    setState(() => _status = s);
  }

  double? _parseKg(String raw) {
    final s = raw.trim().replaceAll(',', '.');
    if (s.isEmpty) return null;
    return double.tryParse(s);
  }

  int? _parseCm(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    final v = double.tryParse(s);
    if (v == null) return null;
    return v.round();
  }

  String _formatDate(DateTime? d) {
    if (d == null) return 'Select date';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _pickCaughtDate() async {
    final now = DateTime.now();
    final initial = _caughtDate ?? DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1),
    );

    if (picked == null) return;

    setState(() {
      _caughtDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _retakePhoto() async {
    if (_saving) return;

    final newPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );

    if (newPath == null || newPath.isEmpty) return;

    setState(() {
      _localImagePath = newPath;
    });
  }

  Widget _buildPhotoBlock() {
    final hasLocal = _localImagePath != null && _localImagePath!.isNotEmpty;
    final hasRemote =
        _existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 16 / 10,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasLocal)
                  Image.file(File(_localImagePath!), fit: BoxFit.cover)
                else if (hasRemote)
                  Image.network(
                    _existingPhotoUrl!,
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, p) => p == null
                        ? child
                        : const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                    errorBuilder: (_, __, ___) =>
                        const Center(child: Icon(Icons.broken_image)),
                  )
                else
                  Container(
                    color: Colors.black12,
                    child: const Center(child: Icon(Icons.photo, size: 48)),
                  ),
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: FilledButton.tonalIcon(
                    onPressed: _saving ? null : _retakePhoto,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Retake'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_caughtDate == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Select catch date')));
      return;
    }

    // New catch requires a photo (camera-first app)
    if (!widget.isEdit &&
        (_localImagePath == null || _localImagePath!.isEmpty)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please add a photo')));
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _status = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('Not signed in');

      final species = _speciesCtrl.text.trim();
      final location = _locationCtrl.text.trim();
      final weightKg = _parseKg(_weightCtrl.text);
      final lengthCm = _parseCm(_lengthCtrl.text);
      final caughtAt = Timestamp.fromDate(_caughtDate!);

      final localChosenPath = _localImagePath;

      if (widget.isEdit) {
        // EDIT: Update fields immediately; if photo changed, queue upload
        final catchId = widget.catchRef!.id;

        await widget.catchRef!.update({
          'species': species.isEmpty ? null : species,
          'weightKg': weightKg,
          'lengthCm': lengthCm,
          'location': location.isEmpty ? null : location,
          'caughtAt': caughtAt,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (localChosenPath != null && localChosenPath.isNotEmpty) {
          _setStatus('Queuing upload…');
          final persisted = await UploadQueueService.instance
              .persistImageToAppDir(catchId: catchId, sourcePath: localChosenPath);

          await UploadQueueService.instance.enqueue(
            catchId: catchId,
            localPath: persisted,
          );

          await widget.catchRef!.update({
            'uploadStatus': 'pending',
            'lastUploadError': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          // best-effort immediate attempt
          _setStatus('Uploading…');
          await UploadQueueService.instance.processQueue();
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catch updated ✅')),
        );
      } else {
        // NEW: create doc first (offline-safe), then queue upload
        final docRef = FirebaseFirestore.instance.collection('catches').doc();
        final catchId = docRef.id;

        await docRef.set({
          'uid': user.uid,
          'species': species.isEmpty ? null : species,
          'weightKg': weightKg,
          'lengthCm': lengthCm,
          'location': location.isEmpty ? null : location,
          'caughtAt': caughtAt,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'isPublic': false,

          // upload state
          'hasPhoto': false,
          'photoPath': null,
          'photoUrl': null,
          'uploadStatus': 'pending',
        });

        _setStatus('Saving photo offline…');
        final persisted = await UploadQueueService.instance
            .persistImageToAppDir(catchId: catchId, sourcePath: localChosenPath!);

        await UploadQueueService.instance.enqueue(
          catchId: catchId,
          localPath: persisted,
        );

        // best-effort immediate attempt
        _setStatus('Uploading…');
        await UploadQueueService.instance.processQueue();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catch saved ✅ (upload may continue)')),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _status = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEdit ? 'Edit Catch' : 'Add Catch';
    final saveText = widget.isEdit ? 'Save changes' : 'Save Catch';

    return WillPopScope(
      onWillPop: () async => !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          automaticallyImplyLeading: !_saving,
        ),
        body: AbsorbPointer(
          absorbing: _saving,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  _buildPhotoBlock(),

                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Caught on'),
                    subtitle: Text(_formatDate(_caughtDate)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: _pickCaughtDate,
                  ),
                  const SizedBox(height: 8),

                  TextFormField(
                    controller: _speciesCtrl,
                    focusNode: _speciesFocus,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_weightFocus),
                    decoration: const InputDecoration(
                      labelText: 'Species',
                      hintText: 'e.g. carp, perch, pike…',
                    ),
                    maxLength: 60,
                  ),

                  TextFormField(
                    controller: _weightCtrl,
                    focusNode: _weightFocus,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_lengthFocus),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Weight',
                      hintText: 'Optional',
                      suffixText: 'kg',
                    ),
                    validator: (v) {
                      final kg = _parseKg(v ?? '');
                      if (kg == null) return null;
                      if (kg < 0.01 || kg > 200) return '0.01 – 200 kg';
                      return null;
                    },
                  ),

                  TextFormField(
                    controller: _lengthCtrl,
                    focusNode: _lengthFocus,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_locationFocus),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Length',
                      hintText: 'Optional',
                      suffixText: 'cm',
                    ),
                    validator: (v) {
                      final cm = _parseCm(v ?? '');
                      if (cm == null) return null;
                      if (cm < 1 || cm > 500) return '1 – 500 cm';
                      return null;
                    },
                  ),

                  TextFormField(
                    controller: _locationCtrl,
                    focusNode: _locationFocus,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      hintText: 'Optional (e.g. under the bridge)',
                    ),
                    maxLength: 80,
                  ),

                  const SizedBox(height: 16),

                  if (_saving) ...[
                    Row(
                      children: [
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_status ?? 'Saving…')),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(saveText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
