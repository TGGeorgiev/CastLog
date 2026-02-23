import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart'; // kept for DocumentReference type only
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../../data/catches/catch_repository.dart';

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
  late final TextEditingController _rigCtrl;
  late final TextEditingController _groundbaitCtrl;
  late final TextEditingController _baitCtrl;
  late final TextEditingController _locationCtrl;

  final _speciesFocus = FocusNode();
  final _weightFocus = FocusNode();
  final _lengthFocus = FocusNode();
  final _rigFocus = FocusNode();
  final _groundbaitFocus = FocusNode();
  final _baitFocus = FocusNode();
  final _locationFocus = FocusNode();

  DateTime? _caughtDate;

  bool _saving = false;

  // Smart suggestions
  List<String> _recentSpecies = [];
  List<String> _recentLocations = [];
  List<String> _recentBaits = [];
  List<String> _recentRigs = [];
  List<String> _recentGroundbaits = [];
  bool _loadingSuggestions = false;

  // Active suggestions state
  String? _activeSuggestionsField;
  List<String> _activeSuggestions = [];
  bool _suggestionsExpanded = true;
  String? _status;

  String? _localImagePath;
  String? _existingPhotoUrl;

  late bool _initialIsPublic;

  @override
  void initState() {
    super.initState();
    final d = widget.initialData ?? const <String, dynamic>{};

    _speciesCtrl = TextEditingController(text: (d['species'] ?? '').toString());

    final weight = d['weightKg'];
    _weightCtrl =
        TextEditingController(text: (weight is num) ? weight.toString() : '');

    final length = d['lengthCm'];
    _lengthCtrl =
        TextEditingController(text: (length is num) ? length.toString() : '');

    _rigCtrl = TextEditingController(text: (d['rig'] ?? '').toString());
    _groundbaitCtrl =
        TextEditingController(text: (d['groundbait'] ?? '').toString());
    _baitCtrl = TextEditingController(text: (d['bait'] ?? '').toString());

    _locationCtrl = TextEditingController(text: (d['location'] ?? '').toString());

    final photoUrl = d['photoUrl'];
    if (photoUrl is String && photoUrl.isNotEmpty) {
      _existingPhotoUrl = photoUrl;
    }

    if (widget.imagePath != null && widget.imagePath!.isNotEmpty) {
      _localImagePath = widget.imagePath;
    }

    final caughtAt = d['caughtAt'];
    // We avoid depending on Timestamp type in demo builds.
    // Firestore Timestamp supports `toDate()`, so we can use dynamic.
    DateTime? parsed;
    try {
      if (caughtAt is DateTime) {
        parsed = caughtAt;
      } else if (caughtAt != null) {
        final dt = (caughtAt as dynamic).toDate();
        if (dt is DateTime) parsed = dt;
      }
    } catch (_) {}

    final now = DateTime.now();
    final base = parsed ?? now;
    _caughtDate = DateTime(base.year, base.month, base.day);

    _initialIsPublic = d['isPublic'] == true;

    _speciesFocus.addListener(
      () => _handleFocusChange('species', _speciesCtrl, _recentSpecies),
    );
    _rigFocus.addListener(
      () => _handleFocusChange('rig', _rigCtrl, _recentRigs),
    );
    _groundbaitFocus.addListener(
      () => _handleFocusChange('groundbait', _groundbaitCtrl, _recentGroundbaits),
    );
    _baitFocus.addListener(
      () => _handleFocusChange('bait', _baitCtrl, _recentBaits),
    );
    _locationFocus.addListener(
      () => _handleFocusChange('location', _locationCtrl, _recentLocations),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadSuggestions();
    });
  }

  @override
  void dispose() {
    _speciesCtrl.dispose();
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _rigCtrl.dispose();
    _groundbaitCtrl.dispose();
    _baitCtrl.dispose();
    _locationCtrl.dispose();

    _speciesFocus.dispose();
    _weightFocus.dispose();
    _lengthFocus.dispose();
    _rigFocus.dispose();
    _groundbaitFocus.dispose();
    _baitFocus.dispose();
    _locationFocus.dispose();

    super.dispose();
  }

  void _setStatus(String? s) {
    if (!mounted) return;
    setState(() => _status = s);
  }

  double? _parseKg(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    return double.tryParse(t.replaceAll(',', '.'));
  }

  int? _parseCm(String s) {
    final t = s.trim();
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  Future<void> _loadSuggestions() async {
    // Keep existing UI feature, but in demo mode it can be empty.
    if (_loadingSuggestions) return;
    setState(() => _loadingSuggestions = true);

    try {
      // If you already had suggestions stored elsewhere, keep it.
      // For now: leave as empty lists (stable behavior).
      _recentSpecies = _recentSpecies;
      _recentLocations = _recentLocations;
      _recentBaits = _recentBaits;
      _recentRigs = _recentRigs;
      _recentGroundbaits = _recentGroundbaits;
    } finally {
      if (mounted) setState(() => _loadingSuggestions = false);
    }
  }

  void _handleFocusChange(
    String field,
    TextEditingController controller,
    List<String> suggestions,
  ) {
    if (!mounted) return;

    if (FocusScope.of(context).focusedChild == null) return;

    if (_getFocusForField(field).hasFocus) {
      final filtered = suggestions
          .where((s) => s.toLowerCase().contains(controller.text.toLowerCase()))
          .take(8)
          .toList();

      setState(() {
        _activeSuggestionsField = field;
        _activeSuggestions = filtered;
        _suggestionsExpanded = true;
      });
    } else {
      if (_activeSuggestionsField == field) {
        setState(() {
          _activeSuggestionsField = null;
          _activeSuggestions = [];
        });
      }
    }
  }

  FocusNode _getFocusForField(String field) {
    switch (field) {
      case 'species':
        return _speciesFocus;
      case 'rig':
        return _rigFocus;
      case 'groundbait':
        return _groundbaitFocus;
      case 'bait':
        return _baitFocus;
      case 'location':
        return _locationFocus;
      default:
        return _speciesFocus;
    }
  }

  TextEditingController _getControllerForField(String field) {
    switch (field) {
      case 'species':
        return _speciesCtrl;
      case 'rig':
        return _rigCtrl;
      case 'groundbait':
        return _groundbaitCtrl;
      case 'bait':
        return _baitCtrl;
      case 'location':
        return _locationCtrl;
      default:
        return _speciesCtrl;
    }
  }

  Future<void> _pickDate() async {
    final l10n = AppLocalizations.of(context);

    final now = DateTime.now();
    final initial = _caughtDate ?? DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
    );

    if (picked == null) return;

    setState(() {
      _caughtDate = DateTime(picked.year, picked.month, picked.day);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.dateSelected)),
    );
  }

  Future<void> _save({required bool makePublic}) async {
    final l10n = AppLocalizations.of(context);
    final repo = CatchRepositoryScope.of(context);

    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_caughtDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.selectCatchDate)),
      );
      return;
    }

    if (!widget.isEdit &&
        (_localImagePath == null || _localImagePath!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.pleaseAddPhoto)),
      );
      return;
    }

    // In Firebase mode require auth. Demo always has a stable uid.
    if (!repo.isDemoMode && (repo.currentUserId == null || repo.currentUserId!.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.notSignedIn)),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _status = makePublic ? l10n.savingAndSharing : l10n.saving;
    });

    try {
      final species = _speciesCtrl.text.trim();
      final location = _locationCtrl.text.trim();
      final weightKg = _parseKg(_weightCtrl.text);
      final lengthCm = _parseCm(_lengthCtrl.text);

      final rig = _rigCtrl.text.trim();
      final groundbait = _groundbaitCtrl.text.trim();
      final bait = _baitCtrl.text.trim();

      final draft = CatchDraft(
        species: species,
        caughtAt: _caughtDate!,
        weightKg: weightKg,
        lengthCm: lengthCm,
        rig: rig.isEmpty ? null : rig,
        groundbait: groundbait.isEmpty ? null : groundbait,
        bait: bait.isEmpty ? null : bait,
        location: location.isEmpty ? null : location,
        localImagePath: (_localImagePath ?? '').trim().isEmpty ? null : _localImagePath,
        existingPhotoUrl: _existingPhotoUrl,
      );

      final id = await repo.upsertCatch(
        catchId: widget.catchRef?.id,
        draft: draft,
        makePublic: makePublic,
        previousIsPublic: _initialIsPublic,
      );

      // Update local state so repeated edits don't reset sharedAt.
      _initialIsPublic = makePublic;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            makePublic ? l10n.catchSavedAndSharedUploadMayRetry : l10n.catchSavedUploadMayRetry,
          ),
        ),
      );

      Navigator.of(context).pop(id);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.saveFailed(e.toString()))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _status = null;
        });
      }
    }
  }

  Widget _buildInlineSuggestions(String field) {
    if (_activeSuggestionsField != field || _activeSuggestions.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _activeSuggestions.map((suggestion) {
          return ActionChip(
            label: Text(suggestion),
            avatar: const Icon(Icons.history, size: 16),
            onPressed: () {
              final controller = _getControllerForField(field);
              controller.text = suggestion;
              setState(() {
                _activeSuggestionsField = null;
                _activeSuggestions = [];
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _photoPreview(AppLocalizations l10n) {
    final p = (_localImagePath ?? '').trim();
    if (p.isNotEmpty && File(p).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(File(p), fit: BoxFit.cover),
      );
    }

    if (_existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          _existingPhotoUrl!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.black12,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.photo, size: 48),
          const SizedBox(height: 8),
          Text(l10n.pleaseAddPhoto, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = widget.isEdit ? l10n.edit : l10n.addCatchTitle;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            tooltip: l10n.selectCatchDate,
            onPressed: _saving ? null : _pickDate,
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: _photoPreview(l10n),
              ),
              const SizedBox(height: 12),

              if (_status != null) ...[
                Text(_status!, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 10),
              ],

              TextFormField(
                controller: _speciesCtrl,
                focusNode: _speciesFocus,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.speciesLabel),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return l10n.requiredField;
                  return null;
                },
                onFieldSubmitted: (_) => _weightFocus.requestFocus(),
              ),
              _buildInlineSuggestions('species'),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weightCtrl,
                      focusNode: _weightFocus,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(labelText: l10n.weightLabel),
                      onFieldSubmitted: (_) => _lengthFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lengthCtrl,
                      focusNode: _lengthFocus,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(labelText: l10n.lengthLabel),
                      onFieldSubmitted: (_) => _rigFocus.requestFocus(),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              TextFormField(
                controller: _rigCtrl,
                focusNode: _rigFocus,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.rigLabel),
                onFieldSubmitted: (_) => _groundbaitFocus.requestFocus(),
              ),
              _buildInlineSuggestions('rig'),

              const SizedBox(height: 10),

              TextFormField(
                controller: _groundbaitCtrl,
                focusNode: _groundbaitFocus,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.groundbaitLabel),
                onFieldSubmitted: (_) => _baitFocus.requestFocus(),
              ),
              _buildInlineSuggestions('groundbait'),

              const SizedBox(height: 10),

              TextFormField(
                controller: _baitCtrl,
                focusNode: _baitFocus,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.baitLureLabel),
                onFieldSubmitted: (_) => _locationFocus.requestFocus(),
              ),
              _buildInlineSuggestions('bait'),

              const SizedBox(height: 10),

              TextFormField(
                controller: _locationCtrl,
                focusNode: _locationFocus,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: l10n.locationLabel),
              ),
              _buildInlineSuggestions('location'),

              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _saving ? null : () => _save(makePublic: false),
                      child: Text(l10n.save),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: _saving ? null : () => _save(makePublic: true),
                      child: Text(l10n.saveAndShare),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}