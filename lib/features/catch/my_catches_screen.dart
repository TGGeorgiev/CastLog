import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import 'catch_details_screen.dart';
import 'edit_catch_screen.dart';
import 'upload_queue_service.dart';
import 'save_to_gallery_service.dart';

enum MyCatchesSort {
  date,
  weightKg,
  lengthCm,
}

class MyCatchesScreen extends StatefulWidget {
  const MyCatchesScreen({super.key});

  @override
  State<MyCatchesScreen> createState() => _MyCatchesScreenState();
}

class _MyCatchesScreenState extends State<MyCatchesScreen> {
  bool _retrying = false;

  // Track share/unshare action per catchId so UI can disable the button/menu item
  final Set<String> _sharingIds = <String>{};

  // Track download action per catchId so UI can disable the menu item / show spinner
  final Set<String> _downloadingIds = <String>{};

  MyCatchesSort _sort = MyCatchesSort.date;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await UploadQueueService.instance.processQueue();
    });
  }

  Future<T> _withTimeout<T>(Future<T> future, Duration timeout) {
    return Future.any(<Future<T>>[
      future,
      Future<T>.delayed(
        timeout,
        () => throw TimeoutException('Operation timed out'),
      ),
    ]);
  }

  Query<Map<String, dynamic>> _buildQuery(String uid) {
    final col = FirebaseFirestore.instance.collection('catches');
    Query<Map<String, dynamic>> q = col.where('uid', isEqualTo: uid);

    switch (_sort) {
      case MyCatchesSort.date:
        q = q.orderBy('createdAt', descending: true);
        break;
      case MyCatchesSort.weightKg:
        q = q.orderBy('weightKg', descending: true);
        break;
      case MyCatchesSort.lengthCm:
        q = q.orderBy('lengthCm', descending: true);
        break;
    }

    return q;
  }

  String _sortLabel(AppLocalizations l10n) {
    switch (_sort) {
      case MyCatchesSort.date:
        return l10n.sortByDate;
      case MyCatchesSort.weightKg:
        return l10n.sortByKg;
      case MyCatchesSort.lengthCm:
        return l10n.sortByCm;
    }
  }

  void _setSort(MyCatchesSort sort) {
    if (_sort == sort) return;
    setState(() => _sort = sort);
  }

  String _formatNum(num v) {
    // Keep it simple and consistent (no extra deps)
    final s = v.toString();
    if (s.endsWith('.0')) return s.substring(0, s.length - 2);
    return s;
  }

  String _buildInfoLine(AppLocalizations l10n, Map<String, dynamic> data) {
    final weight = data['weightKg'];
    final length = data['lengthCm'];
    final locationRaw = data['location'];

    final parts = <String>[];

    // Always show kg/cm placeholders for scanability
    if (weight is num) {
      parts.add('${_formatNum(weight)} ${l10n.kgUnit}');
    } else {
      parts.add('— ${l10n.kgUnit}');
    }

    if (length is num) {
      parts.add('${_formatNum(length)} ${l10n.cmUnit}');
    } else {
      parts.add('— ${l10n.cmUnit}');
    }

    // Location optional
    final location = (locationRaw == null) ? '' : locationRaw.toString().trim();
    if (location.isNotEmpty) parts.add(location);

    // If everything is missing (rare), hide line
    final hasAny = (weight is num) || (length is num) || location.isNotEmpty;
    return hasAny ? parts.join(' • ') : '';
  }

  Future<void> _retryUploads() async {
    final l10n = AppLocalizations.of(context)!;

    if (_retrying) return;
    setState(() => _retrying = true);

    try {
      await _withTimeout<void>(
        UploadQueueService.instance.processQueue(),
        const Duration(seconds: 20),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.retryFinished)),
      );
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.offlineWillRetryLater)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.retryFailed(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;

    final result = await showDialog<bool>(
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
    return result ?? false;
  }

  Future<bool> _confirmUnshare(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.unshareCatchTitle),
        content: Text(l10n.unshareCatchBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.unshare),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  Future<void> _shareToFeed({
    required DocumentReference<Map<String, dynamic>> ref,
    required String catchId,
  }) async {
    final l10n = AppLocalizations.of(context)!;

    if (_sharingIds.contains(catchId)) return;
    setState(() => _sharingIds.add(catchId));

    try {
      await _withTimeout<void>(
        ref.update({
          'isPublic': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        const Duration(seconds: 10),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.sharedToFeedSuccess)),
      );
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.offlineWillSyncLater)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.shareFailed(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _sharingIds.remove(catchId));
    }
  }

  Future<void> _unshareFromFeed({
    required DocumentReference<Map<String, dynamic>> ref,
    required String catchId,
  }) async {
    final l10n = AppLocalizations.of(context)!;

    if (_sharingIds.contains(catchId)) return;
    setState(() => _sharingIds.add(catchId));

    try {
      await _withTimeout<void>(
        ref.update({
          'isPublic': false,
          'updatedAt': FieldValue.serverTimestamp(),
        }),
        const Duration(seconds: 10),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.unsharedFromFeedSuccess)),
      );
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.offlineWillSyncLater)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.unshareFailed(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _sharingIds.remove(catchId));
    }
  }

  Future<void> _downloadPhotoToGallery({
    required String catchId,
    required Map<String, dynamic> data,
  }) async {
    final l10n = AppLocalizations.of(context)!;

    if (_downloadingIds.contains(catchId)) return;
    setState(() => _downloadingIds.add(catchId));

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.savingToGallery)),
    );

    try {
      final photoUrl = data['photoUrl'] as String?;

      // Local-first if Firestore stores any local path key (optional).
      final localPath = (data['localPhotoPath'] as String?) ??
          (data['photoLocalPath'] as String?) ??
          (data['photoFilePath'] as String?) ??
          (data['localPath'] as String?);

      final caughtAtTs = data['caughtAt'];
      DateTime? takenAt;
      if (caughtAtTs is Timestamp) {
        takenAt = caughtAtTs.toDate();
      }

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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.saveToGalleryFailedWithError(e.toString()))),
      );
    } finally {
      if (mounted) setState(() => _downloadingIds.remove(catchId));
    }
  }

  Widget _thumbWithStatus({
    required String? photoUrl,
    required String? uploadStatus,
  }) {
    final base = (photoUrl == null || photoUrl.isEmpty)
        ? Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.photo, size: 20),
          )
        : ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              photoUrl,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const SizedBox(
                  width: 48,
                  height: 48,
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
              errorBuilder: (_, __, ___) {
                return Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.broken_image, size: 20),
                );
              },
            ),
          );

    IconData? badge;
    if (uploadStatus == 'pending') badge = Icons.schedule;
    if (uploadStatus == 'failed') badge = Icons.warning_amber_rounded;

    if (badge == null) return base;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        base,
        Positioned(
          right: -6,
          bottom: -6,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(blurRadius: 6, offset: Offset(0, 2)),
              ],
            ),
            child: Icon(badge, size: 16),
          ),
        ),
      ],
    );
  }

  Widget _emptyState(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo_camera, size: 56),
            const SizedBox(height: 12),
            Text(
              l10n.noCatchesYetTitle,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.noCatchesYetSubtitle,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _shareButton({
    required bool isPublic,
    required bool isBusy,
    required VoidCallback onShare,
  }) {
    final l10n = AppLocalizations.of(context)!;

    if (isBusy) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return TextButton.icon(
      onPressed: isPublic ? null : onShare,
      icon: const Icon(Icons.rss_feed, size: 20),
      label: Text(isPublic ? l10n.sharedShort : l10n.shareShort),
      style: TextButton.styleFrom(
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final user = FirebaseAuth.instance.currentUser!;
    final query = _buildQuery(user.uid);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myCatchesTitle),
        actions: [
          PopupMenuButton<String>(
            tooltip: l10n.moreActions,
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'sort_date') {
                _setSort(MyCatchesSort.date);
              } else if (value == 'sort_kg') {
                _setSort(MyCatchesSort.weightKg);
              } else if (value == 'sort_cm') {
                _setSort(MyCatchesSort.lengthCm);
              } else if (value == 'retry_uploads') {
                await _retryUploads();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem<String>(
                enabled: false,
                child: Text(
                  l10n.sortByLabel(_sortLabel(l10n)),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              CheckedPopupMenuItem<String>(
                value: 'sort_date',
                checked: _sort == MyCatchesSort.date,
                child: Text(l10n.sortByDate),
              ),
              CheckedPopupMenuItem<String>(
                value: 'sort_kg',
                checked: _sort == MyCatchesSort.weightKg,
                child: Text(l10n.sortByKg),
              ),
              CheckedPopupMenuItem<String>(
                value: 'sort_cm',
                checked: _sort == MyCatchesSort.lengthCm,
                child: Text(l10n.sortByCm),
              ),
              const PopupMenuDivider(),
              PopupMenuItem<String>(
                value: 'retry_uploads',
                enabled: !_retrying,
                child: Row(
                  children: [
                    const Icon(Icons.refresh, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.retryUploads)),
                    if (_retrying) ...[
                      const SizedBox(width: 10),
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.errorPrefix(snapshot.error.toString())),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];
          if (docs.isEmpty) return _emptyState(context);

          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final speciesRaw = data['species'];
              final species =
                  (speciesRaw == null || speciesRaw.toString().trim().isEmpty)
                      ? l10n.unknownSpecies
                      : speciesRaw.toString();

              final photoUrl = data['photoUrl'] as String?;
              final uploadStatus = data['uploadStatus'] as String?;
              final caughtAt = data['caughtAt'] as Timestamp?;
              final dateText = caughtAt == null
                  ? ''
                  : caughtAt.toDate().toLocal().toString().split(' ').first;

              final isPublic = data['isPublic'] == true;
              final isBusyShare = _sharingIds.contains(doc.id);
              final isBusyDownload = _downloadingIds.contains(doc.id);

              final infoLine = _buildInfoLine(l10n, data);

              return ListTile(
                leading: _thumbWithStatus(
                  photoUrl: photoUrl,
                  uploadStatus: uploadStatus,
                ),
                title: Text(
                  species,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (infoLine.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          infoLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (dateText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('${l10n.caughtOn} $dateText'),
                      ),
                    const SizedBox(height: 6),
                    _shareButton(
                      isPublic: isPublic,
                      isBusy: isBusyShare,
                      onShare: () => _shareToFeed(
                        ref: doc.reference,
                        catchId: doc.id,
                      ),
                    ),
                  ],
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    if (value == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => EditCatchScreen(
                            catchRef: doc.reference,
                            initialData: data,
                          ),
                        ),
                      );
                    } else if (value == 'download') {
                      await _downloadPhotoToGallery(
                        catchId: doc.id,
                        data: data,
                      );
                    } else if (value == 'unshare') {
                      final ok = await _confirmUnshare(context);
                      if (!ok) return;

                      await _unshareFromFeed(
                        ref: doc.reference,
                        catchId: doc.id,
                      );
                    } else if (value == 'delete') {
                      final ok = await _confirmDelete(context);
                      if (ok) await doc.reference.delete();
                    }
                  },
                  itemBuilder: (ctx) => [
                    PopupMenuItem(value: 'edit', child: Text(l10n.edit)),
                    PopupMenuItem(
                      value: 'download',
                      enabled: !isBusyDownload,
                      child: Row(
                        children: [
                          const Icon(Icons.download, size: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(l10n.downloadPhoto)),
                          if (isBusyDownload) ...[
                            const SizedBox(width: 10),
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (isPublic)
                      PopupMenuItem(
                        value: 'unshare',
                        enabled: !isBusyShare,
                        child: Row(
                          children: [
                            const Icon(Icons.visibility_off, size: 18),
                            const SizedBox(width: 10),
                            Expanded(child: Text(l10n.unshare)),
                            if (isBusyShare) ...[
                              const SizedBox(width: 10),
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ],
                          ],
                        ),
                      ),
                    PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                  ],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          CatchDetailsScreen(catchRef: doc.reference),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
