import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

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
  bool _suggestionsExpanded = true; // Start expanded to show users the feature
  String? _status;

  String? _localImagePath;
  String? _existingPhotoUrl;

  // ✅ Track initial isPublic so we can set/delete sharedAt ONLY on transitions.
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

    _locationCtrl =
        TextEditingController(text: (d['location'] ?? '').toString());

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

    _initialIsPublic = d['isPublic'] == true;
    
    // Add focus listeners to show floating suggestions
    _speciesFocus.addListener(() => _handleFocusChange('species', _speciesCtrl, _recentSpecies));
    _rigFocus.addListener(() => _handleFocusChange('rig', _rigCtrl, _recentRigs));
    _groundbaitFocus.addListener(() => _handleFocusChange('groundbait', _groundbaitCtrl, _recentGroundbaits));
    _baitFocus.addListener(() => _handleFocusChange('bait', _baitCtrl, _recentBaits));
    _locationFocus.addListener(() => _handleFocusChange('location', _locationCtrl, _recentLocations));
    
    // Load smart suggestions for new catches
    if (!widget.isEdit) {
      _loadSuggestions();
    }
  }
  
  void _handleFocusChange(String field, TextEditingController controller, List<String> suggestions) {
    if (!widget.isEdit && controller.text.isEmpty && suggestions.isNotEmpty) {
      // Show suggestions when field is focused and empty
      final focusNode = _getFocusNodeForField(field);
      if (focusNode.hasFocus) {
        setState(() {
          _activeSuggestionsField = field;
          _activeSuggestions = suggestions.take(3).toList();
        });
      } else {
        // Hide when focus lost
        setState(() {
          _activeSuggestionsField = null;
          _activeSuggestions = [];
        });
      }
    } else if (controller.text.isNotEmpty) {
      // Hide when user starts typing
      setState(() {
        _activeSuggestionsField = null;
        _activeSuggestions = [];
      });
    }
  }
  
  FocusNode _getFocusNodeForField(String field) {
    switch (field) {
      case 'species': return _speciesFocus;
      case 'rig': return _rigFocus;
      case 'groundbait': return _groundbaitFocus;
      case 'bait': return _baitFocus;
      case 'location': return _locationFocus;
      default: return _speciesFocus;
    }
  }
  
  TextEditingController _getControllerForField(String field) {
    switch (field) {
      case 'species': return _speciesCtrl;
      case 'rig': return _rigCtrl;
      case 'groundbait': return _groundbaitCtrl;
      case 'bait': return _baitCtrl;
      case 'location': return _locationCtrl;
      default: return _speciesCtrl;
    }
  }

  Future<void> _loadSuggestions() async {
    setState(() => _loadingSuggestions = true);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;
      
      // Get last 15 catches to find patterns
      final snapshot = await FirebaseFirestore.instance
          .collection('catches')
          .where('uid', isEqualTo: user.uid)
          .orderBy('createdAt', descending: true)
          .limit(15)
          .get();
      
      final species = <String>{};
      final locations = <String>{};
      final baits = <String>{};
      final rigs = <String>{};
      final groundbaits = <String>{};
      
      for (final doc in snapshot.docs) {
        final data = doc.data();
        
        final sp = data['species']?.toString().trim();
        if (sp != null && sp.isNotEmpty) species.add(sp);
        
        final loc = data['location']?.toString().trim();
        if (loc != null && loc.isNotEmpty) locations.add(loc);
        
        final bait = data['bait']?.toString().trim();
        if (bait != null && bait.isNotEmpty) baits.add(bait);
        
        final rig = data['rig']?.toString().trim();
        if (rig != null && rig.isNotEmpty) rigs.add(rig);
        
        final gb = data['groundbait']?.toString().trim();
        if (gb != null && gb.isNotEmpty) groundbaits.add(gb);
      }
      
      if (mounted) {
        setState(() {
          _recentSpecies = species.take(5).toList();
          _recentLocations = locations.take(5).toList();
          _recentBaits = baits.take(5).toList();
          _recentRigs = rigs.take(5).toList();
          _recentGroundbaits = groundbaits.take(5).toList();
          _loadingSuggestions = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingSuggestions = false);
      }
    }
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

  String _formatDate(BuildContext context, DateTime? d) {
    final l10n = AppLocalizations.of(context);
    if (d == null) return l10n.selectDate;

    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Future<void> _pickCaughtDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final initial = _caughtDate ?? today;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: today,
    );

    if (picked == null) return;

    setState(() {
      _caughtDate = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Widget _buildPhotoBlock() {
    final l10n = AppLocalizations.of(context);

    final hasLocal = _localImagePath != null && _localImagePath!.isNotEmpty;
    final hasRemote = _existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          onTap: (hasLocal || hasRemote)
              ? () {
                  // Open fullscreen photo viewer
                  Widget photoWidget;
                  if (hasLocal) {
                    photoWidget = Image.file(
                      File(_localImagePath!),
                      fit: BoxFit.contain,
                    );
                  } else {
                    photoWidget = Image.network(
                      _existingPhotoUrl!,
                      fit: BoxFit.contain,
                    );
                  }

                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => _FullscreenPhotoViewer(
                        photoWidget: photoWidget,
                      ),
                    ),
                  );
                }
              : null,
          child: ClipRRect(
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
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ✅ Helper text under photo (Add only, not Edit)
        if (!widget.isEdit)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              l10n.addCatchPhotoHint,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
      ],
    );
  }

  String _stable4DigitsFromUid(String uid) {
    const int fnvOffset = 0x811C9DC5;
    const int fnvPrime = 0x01000193;

    int hash = fnvOffset;
    for (final c in uid.codeUnits) {
      hash ^= c;
      hash = (hash * fnvPrime) & 0xFFFFFFFF;
    }

    final n = hash % 10000;
    return n.toString().padLeft(4, '0');
  }

  String _fallbackDisplayName({
    required AppLocalizations l10n,
    required String uid,
  }) {
    final digits = _stable4DigitsFromUid(uid);
    return '${l10n.defaultDisplayNamePrefix} #$digits';
  }

  Future<List<String>> _fetchVisibilityGroups(String uid) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get(const GetOptions(source: Source.serverAndCache));

      final raw = snap.data()?['feedDisplayGroups'];
      if (raw is List) {
        return raw
            .whereType<String>()
            .toSet()
            .intersection({'core', 'tackle', 'meta'})
            .toList();
      }
    } catch (_) {}

    return const ['core'];
  }

  Map<String, dynamic> _authorDataForCreate({
    required bool makePublic,
    required AppLocalizations l10n,
    required User user,
  }) {
    if (!makePublic) return const <String, dynamic>{};

    final displayName = (user.displayName ?? '').trim();
    final authorName = displayName.isNotEmpty
        ? displayName
        : _fallbackDisplayName(l10n: l10n, uid: user.uid);

    final photoUrl = (user.photoURL ?? '').trim();

    return <String, dynamic>{
      'authorName': authorName,
      if (photoUrl.isNotEmpty) 'authorPhotoUrl': photoUrl,
    };
  }

  Map<String, dynamic> _authorPatchForUpdate({
    required bool makePublic,
    required AppLocalizations l10n,
    required User user,
  }) {
    if (!makePublic) {
      return <String, dynamic>{
        'authorName': FieldValue.delete(),
        'authorPhotoUrl': FieldValue.delete(),
      };
    }

    final displayName = (user.displayName ?? '').trim();
    final authorName = displayName.isNotEmpty
        ? displayName
        : _fallbackDisplayName(l10n: l10n, uid: user.uid);

    final photoUrl = (user.photoURL ?? '').trim();

    return <String, dynamic>{
      'authorName': authorName,
      if (photoUrl.isNotEmpty)
        'authorPhotoUrl': photoUrl
      else
        'authorPhotoUrl': FieldValue.delete(),
    };
  }

  Future<void> _save({required bool makePublic}) async {
    final l10n = AppLocalizations.of(context);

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

    FocusScope.of(context).unfocus();

    setState(() {
      _saving = true;
      _status = makePublic ? l10n.savingAndSharing : l10n.saving;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception(l10n.notSignedIn);

      final List<String>? visibilityGroups =
          makePublic ? await _fetchVisibilityGroups(user.uid) : null;

      final species = _speciesCtrl.text.trim();
      final location = _locationCtrl.text.trim();
      final weightKg = _parseKg(_weightCtrl.text);
      final lengthCm = _parseCm(_lengthCtrl.text);

      final rig = _rigCtrl.text.trim();
      final groundbait = _groundbaitCtrl.text.trim();
      final bait = _baitCtrl.text.trim();

      final caughtAt = Timestamp.fromDate(_caughtDate!);
      final chosenPath = _localImagePath;

      if (widget.isEdit) {
        final catchId = widget.catchRef!.id;

        // ✅ sharedAt logic (Option A):
        // - private -> public: set sharedAt now
        // - public -> private: delete sharedAt
        // - public -> public or private -> private: do nothing
        final patch = <String, dynamic>{
          'species': species.isEmpty ? null : species,
          'weightKg': weightKg,
          'lengthCm': lengthCm,
          'rig': rig.isEmpty ? null : rig,
          'groundbait': groundbait.isEmpty ? null : groundbait,
          'bait': bait.isEmpty ? null : bait,
          'location': location.isEmpty ? null : location,
          'caughtAt': caughtAt,
          'isPublic': makePublic,
          if (makePublic) 'visibilityGroups': visibilityGroups,
          if (!makePublic) 'visibilityGroups': FieldValue.delete(),
          ..._authorPatchForUpdate(
            makePublic: makePublic,
            l10n: l10n,
            user: user,
          ),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (makePublic && !_initialIsPublic) {
          patch['sharedAt'] = FieldValue.serverTimestamp();
        } else if (!makePublic && _initialIsPublic) {
          patch['sharedAt'] = FieldValue.delete();
        }

        await widget.catchRef!.update(patch);

        // Update local "initial" so subsequent saves don't bump sharedAt.
        _initialIsPublic = makePublic;

        if (chosenPath != null && chosenPath.isNotEmpty) {
          _setStatus(l10n.savingPhotoOffline);

          final persisted =
              await UploadQueueService.instance.persistImageToAppDir(
            catchId: catchId,
            sourcePath: chosenPath,
          );

          await UploadQueueService.instance.enqueue(
            catchId: catchId,
            localPath: persisted,
          );

          await widget.catchRef!.update({
            'uploadStatus': 'pending',
            'lastUploadError': FieldValue.delete(),
            'hasPhoto': false,
            'photoUrl': null,
            'photoPath': null,
            'updatedAt': FieldValue.serverTimestamp(),
          });

          UploadQueueService.instance.processQueue();
        }

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              makePublic
                  ? l10n.catchSavedAndSharedUploadMayRetry
                  : l10n.catchSavedUploadMayRetry,
            ),
          ),
        );
      } else {
        final docRef = FirebaseFirestore.instance.collection('catches').doc();
        final catchId = docRef.id;

        await docRef.set({
          'uid': user.uid,
          'species': species.isEmpty ? null : species,
          'weightKg': weightKg,
          'lengthCm': lengthCm,
          'rig': rig.isEmpty ? null : rig,
          'groundbait': groundbait.isEmpty ? null : groundbait,
          'bait': bait.isEmpty ? null : bait,
          'location': location.isEmpty ? null : location,
          'caughtAt': caughtAt,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'isPublic': makePublic,
          if (makePublic) 'visibilityGroups': visibilityGroups,

          // ✅ sharedAt on create if public (Option A)
          if (makePublic) 'sharedAt': FieldValue.serverTimestamp(),

          ..._authorDataForCreate(
            makePublic: makePublic,
            l10n: l10n,
            user: user,
          ),
          'hasPhoto': false,
          'photoPath': null,
          'photoUrl': null,
          'uploadStatus': 'pending',
        });

        _setStatus(l10n.savingPhotoOffline);

        final persisted =
            await UploadQueueService.instance.persistImageToAppDir(
          catchId: catchId,
          sourcePath: chosenPath!,
        );

        await UploadQueueService.instance.enqueue(
          catchId: catchId,
          localPath: persisted,
        );

        UploadQueueService.instance.processQueue();

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              makePublic
                  ? l10n.catchSavedAndSharedUploadMayRetry
                  : l10n.catchSavedUploadMayRetry,
            ),
          ),
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop();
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final title = widget.isEdit ? l10n.editCatchTitle : l10n.addCatchTitle;
    final saveText = widget.isEdit ? l10n.saveChanges : l10n.saveCatch;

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
                    title: Text(l10n.caughtOn),
                    subtitle: Text(_formatDate(context, _caughtDate)),
                    trailing: const Icon(Icons.calendar_month),
                    onTap: _pickCaughtDate,
                  ),
                  const SizedBox(height: 8),

                  // Species field
                  _buildInlineSuggestions('species'),
                  TextFormField(
                    controller: _speciesCtrl,
                    focusNode: _speciesFocus,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}), // Hide suggestions when typing
                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_weightFocus),
                    decoration: InputDecoration(
                      labelText: l10n.speciesLabel,
                      hintText: l10n.speciesHint,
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
                    decoration: InputDecoration(
                      labelText: l10n.weightLabel,
                      hintText: l10n.optional,
                      suffixText: l10n.kgUnit,
                    ),
                    validator: (v) {
                      final kg = _parseKg(v ?? '');
                      if (kg == null) return null;
                      if (kg < 0.01 || kg > 400) return l10n.weightRangeError;
                      return null;
                    },
                  ),

                  TextFormField(
                    controller: _lengthCtrl,
                    focusNode: _lengthFocus,
                    textInputAction: TextInputAction.next,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_rigFocus),
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.lengthLabel,
                      hintText: l10n.optional,
                      suffixText: l10n.cmUnit,
                    ),
                    validator: (v) {
                      final cm = _parseCm(v ?? '');
                      if (cm == null) return null;
                      if (cm < 1 || cm > 300) return l10n.lengthRangeError;
                      return null;
                    },
                  ),

                  _buildInlineSuggestions('rig'),
                  TextFormField(
                    controller: _rigCtrl,
                    focusNode: _rigFocus,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_groundbaitFocus),
                    decoration: InputDecoration(
                      labelText: l10n.rigLabel,
                      hintText: l10n.optional,
                    ),
                    maxLength: 80,
                  ),

                  _buildInlineSuggestions('groundbait'),
                  TextFormField(
                    controller: _groundbaitCtrl,
                    focusNode: _groundbaitFocus,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_baitFocus),
                    decoration: InputDecoration(
                      labelText: l10n.groundbaitLabel,
                      hintText: l10n.optional,
                    ),
                    maxLength: 80,
                  ),

                  _buildInlineSuggestions('bait'),
                  TextFormField(
                    controller: _baitCtrl,
                    focusNode: _baitFocus,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) => FocusScope.of(context).requestFocus(_locationFocus),
                    decoration: InputDecoration(
                      labelText: l10n.baitLureLabel,
                      hintText: l10n.optional,
                    ),
                    maxLength: 80,
                  ),

                  // Location field
                  _buildInlineSuggestions('location'),
                  TextFormField(
                    controller: _locationCtrl,
                    focusNode: _locationFocus,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                    decoration: InputDecoration(
                      labelText: l10n.locationLabel,
                      hintText: l10n.locationHint,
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
                        Expanded(child: Text(_status ?? l10n.saving)),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],

                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed:
                              _saving ? null : () => _save(makePublic: false),
                          icon: const Icon(Icons.save_outlined),
                          label: Text(saveText),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed:
                              _saving ? null : () => _save(makePublic: true),
                          icon: const Icon(Icons.public),
                          label: Text(l10n.saveAndShare),
                        ),
                      ),
                    ],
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

/// Fullscreen photo viewer with pinch-to-zoom
class _FullscreenPhotoViewer extends StatelessWidget {
  const _FullscreenPhotoViewer({required this.photoWidget});

  final Widget photoWidget;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Photo with zoom capability
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 1.0,
              maxScale: 4.0,
              child: Center(
                child: photoWidget,
              ),
            ),
          ),

          // Close button (X) top-left
          Positioned(
            left: 8,
            top: 8,
            child: SafeArea(
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}