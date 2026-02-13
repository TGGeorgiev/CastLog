import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';
import 'save_to_gallery_service.dart';

class CatchViewScreen extends StatefulWidget {
  const CatchViewScreen({
    super.key,
    required this.catchRef,
  });

  final DocumentReference<Map<String, dynamic>> catchRef;

  @override
  State<CatchViewScreen> createState() => _CatchViewScreenState();
}

class _CatchViewScreenState extends State<CatchViewScreen> {
  bool _busy = false;

  String? _localPathFromDoc(Map<String, dynamic> data) {
    return (data['localPhotoPath'] as String?) ??
        (data['photoLocalPath'] as String?) ??
        (data['photoFilePath'] as String?) ??
        (data['localPath'] as String?);
  }

  Widget _photoWidget({
    required Map<String, dynamic> data,
    required String? photoUrl,
  }) {
    final localPath = _localPathFromDoc(data);

    final hasLocal = localPath != null && localPath.isNotEmpty;
    final localFile = hasLocal ? File(localPath) : null;

    if (localFile != null && localFile.existsSync()) {
      return Image.file(localFile, fit: BoxFit.cover);
    }

    if (photoUrl != null && photoUrl.trim().isNotEmpty) {
      return Image.network(
        photoUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        },
        errorBuilder: (_, __, ___) =>
            const Center(child: Icon(Icons.broken_image, size: 40)),
      );
    }

    return Container(
      color: Colors.black12,
      child: const Center(child: Icon(Icons.photo, size: 48)),
    );
  }

  String _formatNum(num v) {
    final s = v.toString();
    if (s.endsWith('.0')) return s.substring(0, s.length - 2);
    return s;
  }

  Future<void> _updateField({
    required Map<String, dynamic> data,
    required Map<String, dynamic> patch,
  }) async {
    setState(() => _busy = true);
    try {
      await widget.catchRef.update({
        ...patch,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmDownload(AppLocalizations l10n) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.downloadPhoto),
        content: Text(l10n.confirmDownloadPhotoBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.downloadPhoto),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<bool> _confirmToggleShare(
    AppLocalizations l10n, {
    required bool isPublic,
  }) async {
    final title = isPublic ? l10n.unshareCatchTitle : l10n.shareToFeed;
    final body = isPublic ? l10n.unshareCatchBody : l10n.confirmShareToFeedBody;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isPublic ? l10n.unshare : l10n.shareShort),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<double?> _editKgAutoSave({
    required AppLocalizations l10n,
    required double? initial,
  }) async {
    final controller = TextEditingController(
      text: initial == null ? '' : _formatNum(initial),
    );

    final result = await showDialog<String?>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return WillPopScope(
          onWillPop: () async {
            Navigator.of(ctx).pop(controller.text);
            return false;
          },
          child: AlertDialog(
            title: Row(
              children: [
                Expanded(child: Text(l10n.weightLabel)),
                IconButton(
                  tooltip: l10n.moreActions,
                  onPressed: () => Navigator.of(ctx).pop(controller.text),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            content: TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                suffixText: l10n.kgUnit,
                hintText: l10n.optional,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text(l10n.cancel),
              ),
            ],
          ),
        );
      },
    );

    final raw = (result ?? '').trim().replaceAll(',', '.');
    if (result == null) return null;
    if (raw.isEmpty) return null;

    final v = double.tryParse(raw);
    if (v == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.enterValidWeight)),
        );
      }
      return initial;
    }
    if (v < 0.01 || v > 400) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.weightRangeError)),
        );
      }
      return initial;
    }
    return v;
  }

  Future<int?> _editCmAutoSave({
    required AppLocalizations l10n,
    required int? initial,
  }) async {
    final controller = TextEditingController(
      text: initial == null ? '' : initial.toString(),
    );

    final result = await showDialog<String?>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return WillPopScope(
          onWillPop: () async {
            Navigator.of(ctx).pop(controller.text);
            return false;
          },
          child: AlertDialog(
            title: Row(
              children: [
                Expanded(child: Text(l10n.lengthLabel)),
                IconButton(
                  tooltip: l10n.moreActions,
                  onPressed: () => Navigator.of(ctx).pop(controller.text),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            content: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                suffixText: l10n.cmUnit,
                hintText: l10n.optional,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(null),
                child: Text(l10n.cancel),
              ),
            ],
          ),
        );
      },
    );

    final raw = (result ?? '').trim();
    if (result == null) return null;
    if (raw.isEmpty) return null;

    final v = int.tryParse(raw);
    if (v == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.enterValidWeight)),
        );
      }
      return initial;
    }
    if (v < 1 || v > 300) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.lengthRangeError)),
        );
      }
      return initial;
    }
    return v;
  }

  Future<String?> _editTextBottomSheetAutoSave({
    required AppLocalizations l10n,
    required String title,
    required String? initial,
  }) async {
    final controller = TextEditingController(text: (initial ?? '').toString());

    final result = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final bottomPadding = MediaQuery.of(ctx).viewInsets.bottom;

        return WillPopScope(
          onWillPop: () async {
            Navigator.of(ctx).pop(controller.text);
            return false;
          },
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.moreActions,
                      onPressed: () => Navigator.of(ctx).pop(controller.text),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: controller,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => Navigator.of(ctx).pop(controller.text),
                  decoration: InputDecoration(hintText: l10n.optional),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.of(ctx).pop(null),
                    child: Text(l10n.cancel),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result == null) return null;
    final trimmed = result.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Widget _rssScratchedIcon({required bool scratched}) {
    return Stack(
      alignment: Alignment.center,
      children: [
        const Icon(Icons.rss_feed),
        if (scratched)
          Transform.rotate(
            angle: -0.6,
            child: Container(
              width: 24,
              height: 2,
              color: Colors.redAccent,
            ),
          ),
      ],
    );
  }

  Future<void> _downloadToGallery({
    required AppLocalizations l10n,
    required String catchId,
    required Map<String, dynamic> data,
  }) async {
    final photoUrl = data['photoUrl'] as String?;
    final localPath = _localPathFromDoc(data);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.savingToGallery)),
    );

    final caughtAtTs = data['caughtAt'];
    DateTime? takenAt;
    if (caughtAtTs is Timestamp) takenAt = caughtAtTs.toDate();

    final result = await SaveToGalleryService.instance.savePhoto(
      context: context,
      fileNameBase: 'castlog_$catchId',
      localPath: localPath,
      photoUrl: photoUrl,
      takenAt: takenAt,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    if (result == SaveToGalleryResult.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.savedToGallery)),
      );
    } else if (result == SaveToGalleryResult.permissionDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.galleryPermissionDenied)),
      );
    } else if (result == SaveToGalleryResult.photoUnavailableOffline) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.photoUnavailableOffline)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.saveToGalleryFailed)),
      );
    }
  }

  Future<void> _deleteCatch(AppLocalizations l10n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteCatchTitle),
        content: Text(l10n.deleteCatchBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );

    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await widget.catchRef.delete();
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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

  // ---------- UI helpers (chips like MyCatches/Feed) ----------

  Widget _chip({
    required String text,
    required VoidCallback? onTap,
  }) {
    final cs = Theme.of(context).colorScheme;

    final base = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceVariant.withOpacity(0.7),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.6)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );

    if (onTap == null) return base;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: _busy ? null : onTap,
        child: base,
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _editableRow({
    required BuildContext context,
    required String title,
    required String valueOrPlaceholder,
    required VoidCallback? onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(valueOrPlaceholder),
      trailing: const Icon(Icons.chevron_right),
      onTap: _busy ? null : onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: widget.catchRef.snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snap.hasError) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.errorPrefix(snap.error.toString())),
              ),
            ),
          );
        }

        final doc = snap.data;
        final data = doc?.data();
        if (doc == null || !doc.exists || data == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: Text(l10n.catchNoLongerExists)),
          );
        }

        final catchId = doc.id;

        final speciesRaw = data['species'];
        final species =
            (speciesRaw == null || speciesRaw.toString().trim().isEmpty)
                ? l10n.unknownSpecies
                : speciesRaw.toString().trim();

        final weight = data['weightKg'];
        final length = data['lengthCm'];

        final rig = data['rig']?.toString().trim();
        final groundbait = data['groundbait']?.toString().trim();
        final bait = data['bait']?.toString().trim();

        final locationRaw = data['location'];
        final location =
            (locationRaw == null) ? '' : locationRaw.toString().trim();

        final caughtAt = data['caughtAt'] as Timestamp?;
        final dateText = caughtAt == null
            ? null
            : caughtAt.toDate().toLocal().toString().split(' ').first;

        final photoUrl = data['photoUrl'] as String?;
        final isPublic = data['isPublic'] == true;

        final kgText = (weight is num)
            ? '${_formatNum(weight)} ${l10n.kgUnit}'
            : '— ${l10n.kgUnit}';
        final cmText = (length is num)
            ? '${_formatNum(length)} ${l10n.cmUnit}'
            : '— ${l10n.cmUnit}';
        final locText = location.isNotEmpty ? location : l10n.optional;

        return Scaffold(
          appBar: AppBar(
            title: Text(species, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: l10n.downloadPhoto,
                onPressed: _busy
                    ? null
                    : () async {
                        final ok = await _confirmDownload(l10n);
                        if (!ok) return;
                        await _downloadToGallery(
                          l10n: l10n,
                          catchId: catchId,
                          data: data,
                        );
                      },
                icon: const Icon(Icons.download),
              ),
              IconButton(
                tooltip: l10n.shareToFeed,
                onPressed: _busy
                    ? null
                    : () async {
                        final ok = await _confirmToggleShare(
                          l10n,
                          isPublic: isPublic,
                        );
                        if (!ok) return;

                        final user = FirebaseAuth.instance.currentUser;
                        final displayName = (user?.displayName ?? '').trim();
                        final authorName = displayName.isNotEmpty
                            ? displayName
                            : l10n.defaultDisplayNamePrefix;
                        final authorPhotoUrl = (user?.photoURL ?? '').trim();

                        final patch = <String, dynamic>{
                          'isPublic': !isPublic,
                        };

                        if (!isPublic) {
                          // ✅ becoming public => set sharedAt now
                          patch['sharedAt'] = FieldValue.serverTimestamp();

                          patch['authorName'] = authorName;
                          if (authorPhotoUrl.isNotEmpty) {
                            patch['authorPhotoUrl'] = authorPhotoUrl;
                          } else {
                            patch['authorPhotoUrl'] = FieldValue.delete();
                          }

                          if (user != null) {
                            final groups =
                                await _fetchVisibilityGroups(user.uid);
                            patch['visibilityGroups'] = groups;
                          } else {
                            patch['visibilityGroups'] = const ['core'];
                          }
                        } else {
                          // ✅ becoming private => remove sharedAt
                          patch['sharedAt'] = FieldValue.delete();

                          patch['authorName'] = FieldValue.delete();
                          patch['authorPhotoUrl'] = FieldValue.delete();
                          patch['visibilityGroups'] = FieldValue.delete();
                        }

                        await _updateField(data: data, patch: patch);
                      },
                icon: _rssScratchedIcon(scratched: isPublic),
              ),
              IconButton(
                tooltip: l10n.delete,
                onPressed: _busy ? null : () => _deleteCatch(l10n),
                icon: const Icon(Icons.delete),
              ),
            ],
          ),
          body: AbsorbPointer(
            absorbing: _busy,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GestureDetector(
                  onTap: () {
                    // Open fullscreen photo viewer
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _FullscreenPhotoViewer(
                          photoWidget: _photoWidget(data: data, photoUrl: photoUrl),
                        ),
                      ),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                      aspectRatio: 16 / 10,
                      child: _photoWidget(data: data, photoUrl: photoUrl),
                    ),
                  ),
                ),

                _sectionHeader(context, l10n.settingsFeedGroupCoreTitle),

                Text(
                  species,
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                const SizedBox(height: 10),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(
                      text: kgText,
                      onTap: () async {
                        final initial =
                            (weight is num) ? weight.toDouble() : null;
                        final v = await _editKgAutoSave(
                          l10n: l10n,
                          initial: initial,
                        );
                        if (v == initial) return;
                        await _updateField(
                          data: data,
                          patch: {'weightKg': v},
                        );
                      },
                    ),
                    _chip(
                      text: cmText,
                      onTap: () async {
                        final initial = (length is num) ? length.toInt() : null;
                        final v = await _editCmAutoSave(
                          l10n: l10n,
                          initial: initial,
                        );
                        if (v == initial) return;
                        await _updateField(
                          data: data,
                          patch: {'lengthCm': v},
                        );
                      },
                    ),
                    _chip(
                      text: locText,
                      onTap: () async {
                        final v = await _editTextBottomSheetAutoSave(
                          l10n: l10n,
                          title: l10n.locationLabel,
                          initial: location.isEmpty ? null : location,
                        );
                        if ((v ?? '') == (location.isEmpty ? '' : location)) {
                          return;
                        }
                        await _updateField(
                          data: data,
                          patch: {'location': v},
                        );
                      },
                    ),
                  ],
                ),

                const Divider(height: 28),

                _sectionHeader(context, l10n.settingsFeedGroupTackleTitle),

                _editableRow(
                  context: context,
                  title: l10n.rigLabel,
                  valueOrPlaceholder:
                      (rig == null || rig.isEmpty) ? l10n.optional : rig,
                  onTap: () async {
                    final v = await _editTextBottomSheetAutoSave(
                      l10n: l10n,
                      title: l10n.rigLabel,
                      initial: rig,
                    );
                    if (v == rig) return;
                    await _updateField(data: data, patch: {'rig': v});
                  },
                ),
                _editableRow(
                  context: context,
                  title: l10n.groundbaitLabel,
                  valueOrPlaceholder: (groundbait == null || groundbait.isEmpty)
                      ? l10n.optional
                      : groundbait,
                  onTap: () async {
                    final v = await _editTextBottomSheetAutoSave(
                      l10n: l10n,
                      title: l10n.groundbaitLabel,
                      initial: groundbait,
                    );
                    if (v == groundbait) return;
                    await _updateField(data: data, patch: {'groundbait': v});
                  },
                ),
                _editableRow(
                  context: context,
                  title: l10n.baitLureLabel,
                  valueOrPlaceholder:
                      (bait == null || bait.isEmpty) ? l10n.optional : bait,
                  onTap: () async {
                    final v = await _editTextBottomSheetAutoSave(
                      l10n: l10n,
                      title: l10n.baitLureLabel,
                      initial: bait,
                    );
                    if (v == bait) return;
                    await _updateField(data: data, patch: {'bait': v});
                  },
                ),

                const Divider(height: 28),

                _sectionHeader(context, l10n.settingsFeedGroupMetaTitle),

                if (dateText != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 110,
                          child: Text(
                            '${l10n.caughtOn}:',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            dateText,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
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