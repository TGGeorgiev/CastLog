import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';
import 'save_to_gallery_service.dart';

import 'camera_capture_screen.dart';
import 'upload_queue_service.dart';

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
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 2),
          );
        },
        errorBuilder: (_, __, ___) => const Center(
          child: Icon(Icons.broken_image, size: 40),
        ),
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

  Widget _bigStat({
    required BuildContext context,
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.headlineSmall),
      ],
    );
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
    if (v < 0.01 || v > 200) {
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
    if (v < 1 || v > 500) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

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

        final location = (data['location'] == null)
            ? null
            : data['location'].toString().trim();
        final caughtAt = data['caughtAt'] as Timestamp?;
        final dateText = caughtAt == null
            ? null
            : caughtAt.toDate().toLocal().toString().split(' ').first;

        final photoUrl = data['photoUrl'] as String?;
        final isPublic = data['isPublic'] == true;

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

                        final patch = <String, dynamic>{'isPublic': !isPublic};

                        if (!isPublic) {
                          // going public -> set author fields + visibilityGroups now
                          patch['authorName'] = authorName;
                          if (authorPhotoUrl.isNotEmpty) {
                            patch['authorPhotoUrl'] = authorPhotoUrl;
                          } else {
                            patch['authorPhotoUrl'] = FieldValue.delete();
                          }

                          if (user != null) {
                            final groups = await _fetchVisibilityGroups(user.uid);
                            patch['visibilityGroups'] = groups; // can be empty
                          } else {
                            patch['visibilityGroups'] = const ['core'];
                          }
                        } else {
                          // going private -> remove public-only fields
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _photoWidget(data: data, photoUrl: photoUrl),
                        Positioned(
                          left: 12,
                          bottom: 12,
                          child: FilledButton.tonalIcon(
                            onPressed: () async {
                              final newPath =
                                  await Navigator.of(context).push<String>(
                                MaterialPageRoute(
                                  builder: (_) => const CameraCaptureScreen(),
                                ),
                              );
                              if (newPath == null || newPath.isEmpty) return;

                              setState(() => _busy = true);

                              try {
                                final persisted = await UploadQueueService
                                    .instance
                                    .persistImageToAppDir(
                                  catchId: catchId,
                                  sourcePath: newPath,
                                );

                                await UploadQueueService.instance.enqueue(
                                  catchId: catchId,
                                  localPath: persisted,
                                );

                                await widget.catchRef.update({
                                  'localPhotoPath': persisted,
                                  'uploadStatus': 'pending',
                                  'photoUrl': null,
                                  'photoPath': null,
                                  'hasPhoto': false,
                                  'updatedAt': FieldValue.serverTimestamp(),
                                });

                                UploadQueueService.instance.processQueue();
                              } finally {
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                            icon: const Icon(Icons.photo_camera),
                            label: Text(l10n.retake),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final initial =
                              (weight is num) ? weight.toDouble() : null;
                          final v = await _editKgAutoSave(
                            l10n: l10n,
                            initial: initial,
                          );
                          if (v == initial) return;
                          await _updateField(data: data, patch: {'weightKg': v});
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: _bigStat(
                            context: context,
                            label: l10n.weightLabel,
                            value: (weight is num)
                                ? '${_formatNum(weight)} ${l10n.kgUnit}'
                                : '— ${l10n.kgUnit}',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final initial =
                              (length is num) ? length.toInt() : null;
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
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: _bigStat(
                            context: context,
                            label: l10n.lengthLabel,
                            value: (length is num)
                                ? '${_formatNum(length)} ${l10n.cmUnit}'
                                : '— ${l10n.cmUnit}',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(height: 1),
                const SizedBox(height: 12),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.speciesLabel),
                  subtitle: Text(species),
                  onTap: () async {
                    final v = await _editTextBottomSheetAutoSave(
                      l10n: l10n,
                      title: l10n.speciesLabel,
                      initial: data['species']?.toString(),
                    );
                    if (v == data['species']) return;
                    await _updateField(data: data, patch: {'species': v});
                  },
                ),

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.rigLabel),
                  subtitle: Text(
                    (rig == null || rig.isEmpty) ? l10n.optional : rig,
                  ),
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

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.groundbaitLabel),
                  subtitle: Text(
                    (groundbait == null || groundbait.isEmpty)
                        ? l10n.optional
                        : groundbait,
                  ),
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

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.baitLureLabel),
                  subtitle: Text(
                    (bait == null || bait.isEmpty) ? l10n.optional : bait,
                  ),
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

                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.locationLabel),
                  subtitle: Text(
                    location == null || location.isEmpty
                        ? l10n.optional
                        : location,
                  ),
                  onTap: () async {
                    final v = await _editTextBottomSheetAutoSave(
                      l10n: l10n,
                      title: l10n.locationLabel,
                      initial: location,
                    );
                    if (v == location) return;
                    await _updateField(data: data, patch: {'location': v});
                  },
                ),

                if (dateText != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.caughtOn),
                    subtitle: Text(dateText),
                    enabled: false,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
