import 'dart:io';

import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

import '../../data/catches/catch_repository.dart';
import 'save_to_gallery_service.dart';

class CatchViewScreen extends StatefulWidget {
  const CatchViewScreen({
    super.key,
    required this.catchId,
  });

  final String catchId;

  @override
  State<CatchViewScreen> createState() => _CatchViewScreenState();
}

class _CatchViewScreenState extends State<CatchViewScreen> {
  bool _busy = false;

  Future<CatchItem?> _load() async {
    final repo = CatchRepositoryScope.of(context);
    return repo.fetchCatchById(catchId: widget.catchId);
  }

  Future<String?> _photoUrlFor(CatchItem item) async {
    final repo = CatchRepositoryScope.of(context);
    return repo.resolvePhotoUrl(
      photoUrl: item.photoUrl,
      photoPath: item.photoPath,
    );
  }

  Widget _photoWidget({
    required CatchItem item,
    required String? photoUrl,
  }) {
    final localPath = (item.localPhotoPath ?? '').trim();
    final hasLocal = localPath.isNotEmpty;
    final localFile = hasLocal ? File(localPath) : null;

    if (localFile != null && localFile.existsSync()) {
      return Image.file(localFile, fit: BoxFit.contain);
    }

    if (photoUrl != null && photoUrl.isNotEmpty) {
      return Image.network(
        photoUrl,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const Center(child: CircularProgressIndicator());
        },
        errorBuilder: (_, __, ___) =>
            const Center(child: Icon(Icons.broken_image)),
      );
    }

    return const Center(child: Icon(Icons.image_not_supported));
  }

  Future<void> _saveToGallery(CatchItem item, String? photoUrl) async {
    final l10n = AppLocalizations.of(context);

    if (_busy) return;
    setState(() => _busy = true);

    try {
      final species =
          item.species.trim().isEmpty ? 'catch' : item.species.trim();
      final safeSpecies =
          species.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_');

      final date =
          (item.caughtAt ?? item.createdAt ?? DateTime.now()).toLocal();

      final fileNameBase =
          'castlog_${safeSpecies}_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';

      final result = await SaveToGalleryService.instance.savePhoto(
        context: context,
        fileNameBase: fileNameBase,
        localPath: item.localPhotoPath,
        photoUrl: photoUrl,
        takenAt: item.caughtAt ?? item.createdAt,
      );

      if (!mounted) return;

      // We use only existing safe localization
      if (result == SaveToGalleryResult.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.savedToGallery)),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.errorGeneric)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.errorGeneric)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _fmtNum(num v) {
    final s = v.toString();
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  Widget _chip(BuildContext context, String text) {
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.catchDetailsTitle),
      ),
      body: FutureBuilder<CatchItem?>(
        future: _load(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final item = snap.data;
          if (item == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  l10n.errorGeneric,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final species = item.species.trim().isEmpty
              ? l10n.catchTitleFallback
              : item.species.trim();

          final chips = <Widget>[];
          if (item.weightKg != null) {
            chips.add(
              _chip(context, '${_fmtNum(item.weightKg!)} ${l10n.kgUnit}'),
            );
          }
          if (item.lengthCm != null) {
            chips.add(
              _chip(context, '${_fmtNum(item.lengthCm!)} ${l10n.cmUnit}'),
            );
          }
          final loc = (item.location ?? '').trim();
          if (loc.isNotEmpty) chips.add(_chip(context, loc));

          return FutureBuilder<String?>(
            future: _photoUrlFor(item),
            builder: (context, photoSnap) {
              final photoUrl = photoSnap.data;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AspectRatio(
                    aspectRatio: 4 / 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ColoredBox(
                        color: Colors.black,
                        child: _photoWidget(
                          item: item,
                          photoUrl: photoUrl,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          species,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        onPressed:
                            _busy ? null : () => _saveToGallery(item, photoUrl),
                        icon: _busy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download),
                        tooltip: 'Download',
                      ),
                    ],
                  ),
                  if (chips.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 8, children: chips),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}