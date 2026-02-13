// my_catches_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';
import 'upload_queue_service.dart';
import 'catch_view_screen.dart';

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
  MyCatchesSort _sort = MyCatchesSort.date;
  bool _isGridView = false; // New: toggle between list and grid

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
      Future<T>.delayed(timeout, () => throw TimeoutException('Operation timed out')),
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
    final s = v.toString();
    if (s.endsWith('.0')) return s.substring(0, s.length - 2);
    return s;
  }

  Future<void> _retryUploads() async {
    final l10n = AppLocalizations.of(context);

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

  Widget _buildDetailChips(AppLocalizations l10n, Map<String, dynamic> data) {
    final weight = data['weightKg'];
    final length = data['lengthCm'];
    final locationRaw = data['location'];

    final chips = <Widget>[];

    if (weight is num) {
      chips.add(_chip('${_formatNum(weight)} ${l10n.kgUnit}'));
    }

    if (length is num) {
      chips.add(_chip('${_formatNum(length)} ${l10n.cmUnit}'));
    }

    final location = (locationRaw == null) ? '' : locationRaw.toString().trim();
    if (location.isNotEmpty) {
      chips.add(_chip(location));
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: chips,
      ),
    );
  }

  Widget _chip(String text) {
    final cs = Theme.of(context).colorScheme;
    return Container(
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
  }

  Widget _emptyState(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated icon with subtle pulse (plays once)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.8, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOut,
              builder: (context, scale, child) {
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.photo_camera,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Text(
              l10n.noCatchesYetTitle,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            // Helpful tip card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: Theme.of(context).colorScheme.secondary,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.emptyStateTip,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final user = FirebaseAuth.instance.currentUser!;
    final query = _buildQuery(user.uid);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myCatchesTitle),
        actions: [
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            tooltip: _isGridView ? l10n.viewList : l10n.viewGrid,
            onPressed: () {
              setState(() => _isGridView = !_isGridView);
            },
          ),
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

          // Switch between list and grid view
          if (_isGridView) {
            return _buildGridView(docs, l10n);
          } else {
            return _buildListView(docs, l10n);
          }
        },
      ),
    );
  }

  Widget _buildListView(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, AppLocalizations l10n) {
    return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();

              final speciesRaw = data['species'];
              final species = (speciesRaw == null || speciesRaw.toString().trim().isEmpty)
                  ? l10n.unknownSpecies
                  : speciesRaw.toString();

              final photoUrl = data['photoUrl'] as String?;
              final uploadStatus = data['uploadStatus'] as String?;
              final caughtAt = data['caughtAt'] as Timestamp?;
              final dateText = caughtAt == null
                  ? ''
                  : caughtAt.toDate().toLocal().toString().split(' ').first;

              final isPublic = data['isPublic'] == true;

              // Fade-in animation for each item
              return AnimatedOpacity(
                opacity: 1.0,
                duration: Duration(milliseconds: 300 + (index * 50)),
                curve: Curves.easeIn,
                child: Dismissible(
                key: Key(doc.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (direction) async {
                  // Show confirmation dialog
                  return await showDialog<bool>(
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
                          style: FilledButton.styleFrom(
                            backgroundColor: Theme.of(ctx).colorScheme.error,
                          ),
                          child: Text(l10n.delete),
                        ),
                      ],
                    ),
                  ) ?? false;
                },
                onDismissed: (direction) async {
                  // Delete from Firestore
                  try {
                    await doc.reference.delete();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.catchDeleted)),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.deleteFailed(e.toString()))),
                      );
                    }
                  }
                },
                background: Container(
                  color: Theme.of(context).colorScheme.error,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(
                    Icons.delete,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                child: ListTile(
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
                      _buildDetailChips(l10n, data),
                      if (dateText.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              Text('${l10n.caughtOn} $dateText'),
                              if (isPublic) ...[
                                const SizedBox(width: 8),
                                const Text('•'),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.rss_feed,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  l10n.sharedShort,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CatchViewScreen(catchRef: doc.reference),
                      ),
                    );
                  },
                ),
              ),
              ); // Close AnimatedOpacity
            },
          );
  }

  Widget _buildGridView(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs, AppLocalizations l10n) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: docs.length,
      itemBuilder: (context, index) {
        final doc = docs[index];
        final data = doc.data();
        final photoUrl = data['photoUrl'] as String?;
        final localPath = data['localPhotoPath'] as String?;

        // Staggered animation for grid
        return AnimatedOpacity(
          opacity: 1.0,
          duration: Duration(milliseconds: 200 + (index * 30)),
          curve: Curves.easeIn,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1.0),
            duration: Duration(milliseconds: 300 + (index * 30)),
            curve: Curves.easeOut,
            builder: (context, scale, child) {
              return Transform.scale(
                scale: scale,
                child: child,
              );
            },
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CatchViewScreen(catchRef: doc.reference),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildGridPhoto(photoUrl, localPath),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridPhoto(String? photoUrl, String? localPath) {
    // Try local file first
    if (localPath != null && localPath.isNotEmpty) {
      final file = File(localPath);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
        );
      }
    }

    // Fallback to network image
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Image.network(
        photoUrl,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            color: Colors.grey[300],
            child: const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (_, __, ___) {
          return Container(
            color: Colors.grey[300],
            child: const Icon(Icons.broken_image, color: Colors.grey),
          );
        },
      );
    }

    // No photo placeholder
    return Container(
      color: Colors.grey[300],
      child: const Icon(Icons.photo, color: Colors.grey),
    );
  }
}