// my_catches_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../../data/catches/catch_repository.dart';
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
  bool _isGridView = false;

  bool _loading = true;
  String? _error;

  List<CatchItem> _items = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Firebase mode only does real work; demo is a no-op.
      await CatchRepositoryScope.of(context).processUploadQueue();
    });
  }

  Widget _demoBadge(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.surfaceVariant.withOpacity(0.75),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.6)),
      ),
      child: Text(
        'DEMO',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Future<T> _withTimeout<T>(Future<T> future, Duration timeout) {
    return Future.any(<Future<T>>[
      future,
      Future<T>.delayed(timeout, () => throw TimeoutException('Operation timed out')),
    ]);
  }

  CatchSortKey _toSortKey() {
    switch (_sort) {
      case MyCatchesSort.date:
        return CatchSortKey.createdAt;
      case MyCatchesSort.weightKg:
        return CatchSortKey.weightKg;
      case MyCatchesSort.lengthCm:
        return CatchSortKey.lengthCm;
    }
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
    _load();
  }

  String _formatNum(num v) {
    final s = v.toString();
    if (s.endsWith('.0')) return s.substring(0, s.length - 2);
    return s;
  }

  Future<void> _load() async {
    final repo = CatchRepositoryScope.of(context);

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uid = repo.currentUserId;
      if (uid == null || uid.isEmpty) {
        // No auth in Firebase mode -> show a friendly empty/error state.
        setState(() {
          _items = const [];
          _loading = false;
        });
        return;
      }

      final items = await repo.fetchMyCatches(
        sort: _toSortKey(),
        descending: true,
      );

      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _retryUploads() async {
    final l10n = AppLocalizations.of(context);
    final repo = CatchRepositoryScope.of(context);

    if (_retrying) return;
    setState(() => _retrying = true);

    try {
      await _withTimeout<void>(
        repo.processUploadQueue(),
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
    required String? localPath,
    required String? uploadStatus,
  }) {
    final hasLocal =
        localPath != null && localPath.isNotEmpty && File(localPath).existsSync();

    final base = hasLocal
        ? ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(localPath!),
              width: 48,
              height: 48,
              fit: BoxFit.cover,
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
          )
        : (photoUrl == null || photoUrl.isEmpty)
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
                      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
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

  Widget _buildDetailChips(AppLocalizations l10n, CatchItem item) {
    final chips = <Widget>[];

    if (item.weightKg != null) {
      chips.add(_chip('${_formatNum(item.weightKg!)} ${l10n.kgUnit}'));
    }

    if (item.lengthCm != null) {
      chips.add(_chip('${_formatNum(item.lengthCm!)} ${l10n.cmUnit}'));
    }

    final location = (item.location ?? '').trim();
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

  Future<void> _deleteCatch(CatchItem item) async {
    final repo = CatchRepositoryScope.of(context);
    final l10n = AppLocalizations.of(context);

    final confirmed = await showDialog<bool>(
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
        ) ??
        false;

    if (!confirmed) return;

    try {
      await repo.deleteCatch(catchId: item.id);
      if (!mounted) return;

      setState(() {
        _items = _items.where((c) => c.id != item.id).toList();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.catchDeleted)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.deleteFailed(e.toString()))),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load once when screen becomes available
    if (_loading && _items.isEmpty && _error == null) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repo = CatchRepositoryScope.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.myCatchesTitle),
        actions: [
          if (repo.isDemoMode) _demoBadge(context),
          IconButton(
            icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
            tooltip: _isGridView ? l10n.viewList : l10n.viewGrid,
            onPressed: () => setState(() => _isGridView = !_isGridView),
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
              } else if (value == 'refresh') {
                await _load();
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
                enabled: !_retrying && !repo.isDemoMode,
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
              PopupMenuItem<String>(
                value: 'refresh',
                child: Row(
                  children: [
                    const Icon(Icons.sync, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l10n.refresh)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (_loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.errorPrefix(_error!)),
              ),
            );
          }

          if (_items.isEmpty) {
            return _emptyState(context);
          }

          return RefreshIndicator(
            onRefresh: _load,
            child: _isGridView
                ? _buildGridView(_items, l10n)
                : _buildListView(_items, l10n),
          );
        },
      ),
    );
  }

  Widget _buildListView(List<CatchItem> items, AppLocalizations l10n) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = items[index];

        final species =
            item.species.trim().isEmpty ? l10n.unknownSpecies : item.species.trim();

        final date = item.caughtAt ?? item.createdAt;
        final dateText = date == null ? '' : date.toLocal().toString().split(' ').first;

        final isPublic = item.isPublic;

        return AnimatedOpacity(
          opacity: 1.0,
          duration: Duration(milliseconds: 300 + (index * 50)),
          curve: Curves.easeIn,
          child: Dismissible(
            key: Key(item.id),
            direction: DismissDirection.endToStart,
            confirmDismiss: (_) async {
              // We confirm inside _deleteCatch for shared dialog logic
              return true;
            },
            onDismissed: (_) async {
              await _deleteCatch(item);
              if (mounted) {
                await _load();
              }
            },
            background: Container(
              color: Theme.of(context).colorScheme.error,
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 20),
              child: const Icon(Icons.delete, color: Colors.white, size: 32),
            ),
            child: ListTile(
              leading: _thumbWithStatus(
                photoUrl: item.photoUrl,
                localPath: item.localPhotoPath,
                uploadStatus: item.uploadStatus,
              ),
              title: Text(
                species,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailChips(l10n, item),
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
                    builder: (_) => CatchViewScreen(catchId: item.id),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridView(List<CatchItem> items, AppLocalizations l10n) {
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        return AnimatedOpacity(
          opacity: 1.0,
          duration: Duration(milliseconds: 200 + (index * 30)),
          curve: Curves.easeIn,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.8, end: 1.0),
            duration: Duration(milliseconds: 300 + (index * 30)),
            curve: Curves.easeOut,
            builder: (context, scale, child) {
              return Transform.scale(scale: scale, child: child);
            },
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CatchViewScreen(catchId: item.id),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: _buildGridPhoto(item),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGridPhoto(CatchItem item) {
    final localPath = item.localPhotoPath;

    if (localPath != null && localPath.isNotEmpty) {
      final file = File(localPath);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover);
      }
    }

    final url = item.photoUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return Container(
            color: Colors.grey[300],
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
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

    return Container(
      color: Colors.grey[300],
      child: const Icon(Icons.photo, color: Colors.grey),
    );
  }
}