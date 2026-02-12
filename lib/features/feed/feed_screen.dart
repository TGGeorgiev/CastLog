import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:exif/exif.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> with TickerProviderStateMixin {
  static const int _pageSize = 10;

  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;

  final ScrollController _scrollController = ScrollController();

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _items = [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;

  bool _isInitialLoading = true;
  bool _isRefreshing = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;

  String? _errorUserMessage;
  String? _errorDebugDetails;

  final Map<String, String> _downloadUrlCache = {};

  // ✅ Cache the Future itself so FutureBuilder doesn't restart on rebuild
  final Map<String, Future<String?>> _photoFutureCache = {};

  // ✅ Cache author name futures (per uid) to avoid flashing + repeated reads
  final Map<String, Future<String>> _authorNameFutureCache = {};

  Timer? _loadMoreDebounce;

  // ✅ Accordion: only one expanded at a time
  String? _expandedCatchId;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _loadMoreDebounce?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _isInitialLoading || _isRefreshing || _isLoadingMore) return;
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 600) {
      _loadMoreDebounce?.cancel();
      _loadMoreDebounce = Timer(const Duration(milliseconds: 150), () {
        if (mounted) _loadMore();
      });
    }
  }

  /// Feed is ordered by sharedAt.
  Query<Map<String, dynamic>> _baseQuery() {
    return _firestore
        .collection('catches')
        .where('isPublic', isEqualTo: true)
        .orderBy('sharedAt', descending: true)
        .limit(_pageSize);
  }

  void _warmImagesForDocs(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    if (!mounted) return;

    for (final d in docs) {
      final data = d.data();
      final fut = _photoFutureFor(data);
      unawaited(() async {
        final url = await fut;
        if (!mounted) return;
        if (url == null || url.isEmpty) return;
        try {
          await precacheImage(NetworkImage(url), context);
        } catch (_) {
          // ignore precache failures
        }
      }());
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isInitialLoading = true;
      _errorUserMessage = null;
      _errorDebugDetails = null;
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
      _expandedCatchId = null;

      _photoFutureCache.clear();
      _authorNameFutureCache.clear();
    });

    try {
      final snap = await _baseQuery()
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      _items.addAll(snap.docs);
      _lastDoc = snap.docs.isNotEmpty ? snap.docs.last : null;
      _hasMore = snap.docs.length == _pageSize;

      _warmImagesForDocs(snap.docs);

      setState(() => _isInitialLoading = false);
    } catch (e) {
      if (!mounted) return;
      _applyError(e);
      setState(() => _isInitialLoading = false);
    }
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;

    setState(() {
      _isRefreshing = true;
      _errorUserMessage = null;
      _errorDebugDetails = null;
      _expandedCatchId = null;

      _photoFutureCache.clear();
      _authorNameFutureCache.clear();
    });

    try {
      final snap = await _baseQuery()
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      _warmImagesForDocs(snap.docs);

      setState(() {
        _items
          ..clear()
          ..addAll(snap.docs);
        _lastDoc = snap.docs.isNotEmpty ? snap.docs.last : null;
        _hasMore = snap.docs.length == _pageSize;
        _isRefreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      _applyError(e);
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore || _lastDoc == null) return;

    setState(() {
      _isLoadingMore = true;
      _errorUserMessage = null;
      _errorDebugDetails = null;
    });

    try {
      final snap = await _baseQuery()
          .startAfterDocument(_lastDoc!)
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      _warmImagesForDocs(snap.docs);

      setState(() {
        _items.addAll(snap.docs);
        _lastDoc = snap.docs.isNotEmpty ? snap.docs.last : _lastDoc;
        _hasMore = snap.docs.length == _pageSize;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      _applyError(e);
      setState(() => _isLoadingMore = false);
    }
  }

  void _applyError(Object e) {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _errorUserMessage = l10n.errorGeneric;
      _errorDebugDetails = e.toString();
    });
  }

  Future<String?> _resolvePhotoUrl(Map<String, dynamic> data) async {
    final url = data['photoUrl'];
    if (url is String && url.isNotEmpty) return url;

    final path = data['photoPath'];
    if (path is! String || path.isEmpty) return null;

    final cached = _downloadUrlCache[path];
    if (cached != null) return cached;

    try {
      final downloadUrl = await _storage.ref(path).getDownloadURL();
      _downloadUrlCache[path] = downloadUrl;
      return downloadUrl;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _photoFutureFor(Map<String, dynamic> data) {
    final path = data['photoPath'];
    final url = data['photoUrl'];

    final key = (path is String && path.isNotEmpty)
        ? 'path:$path'
        : (url is String && url.isNotEmpty)
            ? 'url:$url'
            : 'none:${data.hashCode}';

    return _photoFutureCache.putIfAbsent(key, () => _resolvePhotoUrl(data));
  }

  Future<String> _authorNameFutureFor(Map<String, dynamic> data) {
    final l10n = AppLocalizations.of(context);

    final direct = (data['authorName'] ?? '').toString().trim();
    if (direct.isNotEmpty) return Future.value(direct);

    final uid = (data['uid'] ?? '').toString().trim();
    if (uid.isEmpty) return Future.value(l10n.defaultDisplayNamePrefix);

    return _authorNameFutureCache.putIfAbsent(uid, () async {
      try {
        final snap =
            await _firestore.collection('publicProfiles').doc(uid).get();
        final name = (snap.data()?['displayName'] ?? '').toString().trim();
        if (name.isNotEmpty) return name;

        final current = FirebaseAuth.instance.currentUser;
        if (current != null && current.uid == uid) {
          final authName = (current.displayName ?? '').toString().trim();
          if (authName.isNotEmpty) return authName;
        }
      } catch (_) {}

      return l10n.defaultDisplayNamePrefix;
    });
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }
    return '';
  }

  void _toggleExpanded(String catchId) {
    setState(() {
      _expandedCatchId = (_expandedCatchId == catchId) ? null : catchId;
    });
  }

  Set<String> _parseVisibilityGroups(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<String>()
          .toSet()
          .intersection({'core', 'tackle', 'meta'});
    }
    return {'core'};
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.feedTitle),
        actions: [
          IconButton(
            onPressed: _isInitialLoading ? null : _loadInitial,
            tooltip: l10n.refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (_isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorUserMessage != null && _items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorUserMessage!, textAlign: TextAlign.center),
              if (kDebugMode && _errorDebugDetails != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorDebugDetails!,
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loadInitial,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.tryAgain),
              ),
            ],
          ),
        ),
      );
    }

    if (_items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.public, size: 48),
              const SizedBox(height: 12),
              Text(
                l10n.noPublicCatchesTitle,
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noPublicCatchesSubtitle,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scrollController,
        cacheExtent: 1400,
        itemCount: _items.length + 1,
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return _isLoadingMore
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox(height: 16);
          }

          final doc = _items[index];
          final data = doc.data();
          final catchId = doc.id;

          final expanded = _expandedCatchId == catchId;
          final groups = _parseVisibilityGroups(data['visibilityGroups']);

          return RepaintBoundary(
            child: _FeedCatchCard(
              key: ValueKey(catchId),
              data: data,
              expanded: expanded,
              visibilityGroups: groups,
              onToggle: () {
                HapticFeedback.selectionClick();
                _toggleExpanded(catchId);
              },
              photoFuture: _photoFutureFor(data),
              authorNameFuture: _authorNameFutureFor(data),
              formatDate: _formatDate,
            ),
          );
        },
      ),
    );
  }
}

class _OrientedImageData {
  const _OrientedImageData({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;

  double get aspectRatio =>
      (width > 0 && height > 0) ? (width / height) : (4 / 3);
}

class _FeedCatchCard extends StatelessWidget {
  const _FeedCatchCard({
    super.key,
    required this.data,
    required this.expanded,
    required this.visibilityGroups,
    required this.onToggle,
    required this.photoFuture,
    required this.authorNameFuture,
    required this.formatDate,
  });

  final Map<String, dynamic> data;
  final bool expanded;
  final Set<String> visibilityGroups;
  final VoidCallback onToggle;
  final Future<String?> photoFuture;
  final Future<String> authorNameFuture;
  final String Function(dynamic) formatDate;

  static final Map<String, Future<_OrientedImageData>> _orientedImageFutureCache =
      {};

  Future<_OrientedImageData> _orientedImageFuture(String url) {
    return _orientedImageFutureCache.putIfAbsent(url, () async {
      final byteData = await NetworkAssetBundle(Uri.parse(url)).load(url);
      final originalBytes = byteData.buffer.asUint8List();

      final decoded = img.decodeImage(originalBytes);
      if (decoded == null) {
        return _OrientedImageData(bytes: originalBytes, width: 4, height: 3);
      }

      try {
        return await _applyExifOrientation(decoded, originalBytes);
      } catch (_) {
        return _OrientedImageData(
          bytes: originalBytes,
          width: decoded.width,
          height: decoded.height,
        );
      }
    });
  }

  Future<_OrientedImageData> _applyExifOrientation(
    img.Image decoded,
    Uint8List originalBytes,
  ) async {
    final exif = await readExifFromBytes(originalBytes);

    final tag = exif['Image Orientation'] ?? exif['Orientation'];
    if (tag == null) {
      return _OrientedImageData(
        bytes: originalBytes,
        width: decoded.width,
        height: decoded.height,
      );
    }

    final raw = tag.printable.toString().toLowerCase();

    int? orientation;

    final numOnly = RegExp(r'^\d+$').hasMatch(raw) ? int.tryParse(raw) : null;
    if (numOnly != null) {
      orientation = numOnly;
    } else {
      if (raw.contains('right-top') || (raw.contains('90') && raw.contains('cw'))) {
        orientation = 6;
      } else if (raw.contains('left-bottom') ||
          (raw.contains('90') && (raw.contains('ccw') || raw.contains('acw')))) {
        orientation = 8;
      } else if (raw.contains('bottom-right') || raw.contains('180')) {
        orientation = 3;
      } else if (raw.contains('normal')) {
        orientation = 1;
      }
    }

    if (orientation == null || orientation == 1) {
      return _OrientedImageData(
        bytes: originalBytes,
        width: decoded.width,
        height: decoded.height,
      );
    }

    img.Image rotated = decoded;
    if (orientation == 3) {
      rotated = img.copyRotate(decoded, angle: 180);
    } else if (orientation == 6) {
      rotated = img.copyRotate(decoded, angle: 90);
    } else if (orientation == 8) {
      rotated = img.copyRotate(decoded, angle: -90);
    } else {
      return _OrientedImageData(
        bytes: originalBytes,
        width: decoded.width,
        height: decoded.height,
      );
    }

    final out = img.encodeJpg(rotated, quality: 92);
    return _OrientedImageData(
      bytes: Uint8List.fromList(out),
      width: rotated.width,
      height: rotated.height,
    );
  }

  void _openFullscreen(BuildContext context, String url) {
    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => _FullscreenPhotoViewer(
          heroTag: 'feedPhoto:$url',
          imageFuture: _orientedImageFuture(url),
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  String? _formatKg(dynamic v) {
    if (v is num) {
      final s = v.toDouble().toStringAsFixed(1);
      return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
    }
    return null;
  }

  String? _formatCm(dynamic v) {
    if (v is num) return v.round().toString();
    return null;
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first =
        parts.first.characters.isNotEmpty ? parts.first.characters.first : '?';
    if (parts.length == 1) return first.toUpperCase();
    final second =
        parts[1].characters.isNotEmpty ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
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

  Widget _buildDetailChips(BuildContext context, AppLocalizations l10n) {
    final showCore = visibilityGroups.contains('core');
    final showMeta = visibilityGroups.contains('meta');

    final chips = <Widget>[];

    if (showCore) {
      final weight = _formatKg(data['weightKg']);
      final length = _formatCm(data['lengthCm']);
      if (weight != null) chips.add(_chip(context, '$weight ${l10n.kgUnit}'));
      if (length != null) chips.add(_chip(context, '$length ${l10n.cmUnit}'));
    }

    if (showMeta) {
      final location = (data['location'] ?? '').toString().trim();
      if (location.isNotEmpty) chips.add(_chip(context, location));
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

  Widget _photoSkeleton() {
    return const AspectRatio(
      aspectRatio: 4 / 3,
      child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
    );
  }

  // ✅ FEED RULESET (per your last message):
  // - FEED: width MUST be filled by the photo (no side bars for portrait in feed).
  // - Never stretch (keep natural aspect ratio).
  // - Max photo height = 60% of screen.
  // - Portrait: fitWidth always; if too tall => crop TOP/BOTTOM.
  // - Landscape: fitWidth normally; if clamped => fitHeight (crop LEFT/RIGHT).
  Widget _buildFeedPhoto(BuildContext context, {required String url}) {
    final maxPhotoHeight = MediaQuery.of(context).size.height * 0.50;

    return LayoutBuilder(
      builder: (context, c) {
        final boxW = c.maxWidth;
        final dpr = MediaQuery.of(context).devicePixelRatio;

        return FutureBuilder<_OrientedImageData>(
          future: _orientedImageFuture(url),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return _photoSkeleton();
            }
            final data = snap.data;
            if (data == null) {
              return const SizedBox(
                height: 220,
                child: Center(child: Icon(Icons.broken_image)),
              );
            }

            final aspect = data.aspectRatio; // w/h
            final isPortrait = aspect < 1.0;

            final naturalHFitW = boxW / aspect;
            final bool clamped = naturalHFitW > maxPhotoHeight;
            final double boxH = clamped ? maxPhotoHeight : naturalHFitW;

            final BoxFit fit;
            if (isPortrait) {
              fit = BoxFit.fitWidth;
            } else {
              fit = clamped ? BoxFit.fitHeight : BoxFit.fitWidth;
            }

            final cw = (boxW * dpr).round();
            final ch = (boxH * dpr).round();

            // Intrinsic-size child (real image size). FittedBox will scale it.
            final imageChild = SizedBox(
              width: data.width.toDouble(),
              height: data.height.toDouble(),
              child: Image.memory(
                data.bytes,
                fit: BoxFit.fill, // scaling is controlled by FittedBox
                gaplessPlayback: true,
                cacheWidth: cw > 0 ? cw : null,
                cacheHeight: ch > 0 ? ch : null,
                filterQuality: FilterQuality.low,
              ),
            );

            return SizedBox(
              width: double.infinity,
              height: boxH,
              child: Material(
                color: Colors.black,
                child: InkWell(
                  onTap: () => _openFullscreen(context, url),
                  child: ClipRect(
                    child: Hero(
                      tag: 'feedPhoto:$url',
                      // ✅ IMPORTANT: give tight constraints so FittedBox actually scales to fill width.
                      child: SizedBox.expand(
                        child: FittedBox(
                          fit: fit,
                          alignment: Alignment.center,
                          child: imageChild,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final showCore = visibilityGroups.contains('core');
    final showTackle = visibilityGroups.contains('tackle');
    final showMeta = visibilityGroups.contains('meta');

    final radius = BorderRadius.circular(12);

    final speciesRaw = data['species'];
    final species = (speciesRaw == null || speciesRaw.toString().trim().isEmpty)
        ? l10n.catchTitleFallback
        : speciesRaw.toString().trim();

    final rig = (data['rig'] ?? '').toString().trim();
    final groundbait = (data['groundbait'] ?? '').toString().trim();
    final bait = (data['bait'] ?? '').toString().trim();
    final location = (data['location'] ?? '').toString().trim();
    final date = formatDate(data['caughtAt']);

    final hasTackleDetails =
        rig.isNotEmpty || groundbait.isNotEmpty || bait.isNotEmpty;
    final hasMetaDetails = date.isNotEmpty || location.isNotEmpty;

    final hasAnyDetails =
        (showTackle && hasTackleDetails) || (showMeta && hasMetaDetails);

    final canExpand = hasAnyDetails;

    final elevation = (expanded && canExpand) ? 2.0 : 0.0;
    final titleStyle = Theme.of(context).textTheme.titleMedium;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Card(
        elevation: elevation,
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ✅ Header is NOT tappable
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: FutureBuilder<String>(
                future: authorNameFuture,
                builder: (context, snap) {
                  final authorName =
                      (snap.data ?? '').toString().trim().isNotEmpty
                          ? snap.data!.toString().trim()
                          : l10n.defaultDisplayNamePrefix;

                  return Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        child: Text(_initials(authorName)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            // ✅ Photo tap opens fullscreen
            FutureBuilder<String?>(
              future: photoFuture,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return _photoSkeleton();
                }
                final url = snap.data;
                if (url == null) {
                  return AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.image_not_supported),
                          const SizedBox(height: 6),
                          Text(l10n.photoUnavailable),
                        ],
                      ),
                    ),
                  );
                }

                return _buildFeedPhoto(context, url: url);
              },
            ),

            // ✅ Everything below photo is tappable for expand/collapse.
            // Chevron is on the right next to title.
            if (showCore || showMeta)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: canExpand ? onToggle : null,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: showCore
                                  ? Text(species, style: titleStyle)
                                  : const SizedBox.shrink(),
                            ),
                            if (canExpand)
                              Opacity(
                                opacity: 0.70,
                                child: Icon(
                                  expanded
                                      ? Icons.keyboard_arrow_up
                                      : Icons.keyboard_arrow_down,
                                  size: 26,
                                ),
                              ),
                          ],
                        ),
                        _buildDetailChips(context, l10n),
                      ],
                    ),
                  ),
                ),
              ),

            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: (expanded && canExpand)
                  ? _ExpandedDetails(
                      showTackle: showTackle,
                      showMeta: showMeta,
                      rig: rig,
                      groundbait: groundbait,
                      bait: bait,
                      date: date,
                      location: location,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedDetails extends StatelessWidget {
  const _ExpandedDetails({
    required this.showTackle,
    required this.showMeta,
    required this.rig,
    required this.groundbait,
    required this.bait,
    required this.date,
    required this.location,
  });

  final bool showTackle;
  final bool showMeta;

  final String rig;
  final String groundbait;
  final String bait;
  final String date;
  final String location;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final hasAnyRow = (showTackle &&
            (rig.isNotEmpty || groundbait.isNotEmpty || bait.isNotEmpty)) ||
        (showMeta && (date.isNotEmpty || location.isNotEmpty));

    if (!hasAnyRow) return const SizedBox.shrink();

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Divider(height: 14),
            if (showTackle && rig.isNotEmpty) ...[
              _DetailRow(label: l10n.rigLabel, value: rig),
              const SizedBox(height: 6),
            ],
            if (showTackle && groundbait.isNotEmpty) ...[
              _DetailRow(label: l10n.groundbaitLabel, value: groundbait),
              const SizedBox(height: 6),
            ],
            if (showTackle && bait.isNotEmpty) ...[
              _DetailRow(label: l10n.baitLureLabel, value: bait),
              const SizedBox(height: 6),
            ],
            if (showMeta && date.isNotEmpty) ...[
              _DetailRow(label: l10n.caughtOn, value: date),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text('$label:', style: theme.textTheme.bodySmall),
        ),
        Expanded(
          child: Text(value, style: theme.textTheme.bodyMedium),
        ),
      ],
    );
  }
}

class _FullscreenPhotoViewer extends StatelessWidget {
  const _FullscreenPhotoViewer({
    required this.heroTag,
    required this.imageFuture,
  });

  final String heroTag;
  final Future<_OrientedImageData> imageFuture;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: FutureBuilder<_OrientedImageData>(
                future: imageFuture,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  }
                  final data = snap.data;
                  if (data == null) {
                    return const Icon(Icons.broken_image, color: Colors.white);
                  }

                  return Hero(
                    tag: heroTag,
                    // ✅ Pinch to zoom + pan
                    child: InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      panEnabled: true,
                      scaleEnabled: true,
                      // keeps zooming centered and feels natural
                      boundaryMargin: const EdgeInsets.all(80),
                      child: Image.memory(
                        data.bytes,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.low,
                      ),
                    ),
                  );
                },
              ),
            ),
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
                tooltip: 'Close',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
