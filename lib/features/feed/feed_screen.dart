// (same imports as your current file)
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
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

  // Cache display names by uid (fallback only)
  final Map<String, String> _userNameCache = {};
  final Map<String, Future<String>> _userNameInFlight = {};

  Timer? _loadMoreDebounce;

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

  Query<Map<String, dynamic>> _baseQuery() {
    return _firestore
        .collection('catches')
        .where('isPublic', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .limit(_pageSize);
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isInitialLoading = true;
      _errorUserMessage = null;
      _errorDebugDetails = null;
      _items.clear();
      _lastDoc = null;
      _hasMore = true;
    });

    try {
      final snap = await _baseQuery()
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

      _items.addAll(snap.docs);
      _lastDoc = snap.docs.isNotEmpty ? snap.docs.last : null;
      _hasMore = snap.docs.length == _pageSize;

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
    });

    try {
      final snap = await _baseQuery()
          .get(const GetOptions(source: Source.serverAndCache))
          .timeout(const Duration(seconds: 12));

      if (!mounted) return;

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
    final l10n = AppLocalizations.of(context)!;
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

  // Fallback only (for old docs without authorName)
  Future<String> _resolvePosterNameFromUsers(String uid) {
    final l10n = AppLocalizations.of(context)!;

    final cached = _userNameCache[uid];
    if (cached != null) return Future.value(cached);

    final inFlight = _userNameInFlight[uid];
    if (inFlight != null) return inFlight;

    final fut = () async {
      try {
        final doc = await _firestore
            .collection('users')
            .doc(uid)
            .get(const GetOptions(source: Source.serverAndCache))
            .timeout(const Duration(seconds: 8));

        final data = doc.data();
        final displayName = (data?['displayName'] ?? '').toString().trim();
        final name = displayName.isNotEmpty ? displayName : l10n.anonymousUser;

        _userNameCache[uid] = name;
        return name;
      } catch (_) {
        final name = l10n.anonymousUser;
        _userNameCache[uid] = name;
        return name;
      } finally {
        _userNameInFlight.remove(uid);
      }
    }();

    _userNameInFlight[uid] = fut;
    return fut;
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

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
    final l10n = AppLocalizations.of(context)!;

    if (_isInitialLoading) return const Center(child: CircularProgressIndicator());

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

          return _PublicCatchCard(
            data: _items[index].data(),
            resolvePhotoUrl: _resolvePhotoUrl,
            resolvePosterNameFromUsers: _resolvePosterNameFromUsers,
            formatDate: _formatDate,
          );
        },
      ),
    );
  }
}

class _PublicCatchCard extends StatelessWidget {
  const _PublicCatchCard({
    required this.data,
    required this.resolvePhotoUrl,
    required this.resolvePosterNameFromUsers,
    required this.formatDate,
  });

  final Map<String, dynamic> data;
  final Future<String?> Function(Map<String, dynamic>) resolvePhotoUrl;
  final Future<String> Function(String uid) resolvePosterNameFromUsers;
  final String Function(dynamic) formatDate;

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
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.isNotEmpty ? parts.first.characters.first : '?';
    if (parts.length == 1) return first.toUpperCase();
    final second = parts[1].characters.isNotEmpty ? parts[1].characters.first : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final speciesRaw = data['species'];
    final species = (speciesRaw == null || speciesRaw.toString().trim().isEmpty)
        ? l10n.catchTitleFallback
        : speciesRaw.toString();

    final location = data['location'] as String?;
    final weight = _formatKg(data['weightKg']);
    final length = _formatCm(data['lengthCm']);

    final metaParts = <String>[];
    if (weight != null) metaParts.add('$weight ${l10n.kgUnit}');
    if (length != null) metaParts.add('$length ${l10n.cmUnit}');
    if (location != null && location.trim().isNotEmpty) metaParts.add(location.trim());

    final uid = (data['uid'] ?? '').toString().trim();

    // ✅ NEW: prefer denormalized authorName
    final authorNameRaw = (data['authorName'] ?? '').toString().trim();
    final hasAuthorName = authorNameRaw.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (uid.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: hasAuthorName
                    ? Row(
                        children: [
                          CircleAvatar(radius: 16, child: Text(_initials(authorNameRaw))),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              authorNameRaw,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ],
                      )
                    : FutureBuilder<String>(
                        future: resolvePosterNameFromUsers(uid),
                        builder: (context, snap) {
                          final name = snap.data ?? l10n.anonymousUser;
                          return Row(
                            children: [
                              CircleAvatar(radius: 16, child: Text(_initials(name))),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  name,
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

            FutureBuilder<String?>(
              future: resolvePhotoUrl(data),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Center(child: CircularProgressIndicator()),
                  );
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
                return AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.network(url, fit: BoxFit.cover),
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(species, style: Theme.of(context).textTheme.titleMedium),
                  if (metaParts.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(metaParts.join(' • '),
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                  const SizedBox(height: 4),
                  Text(formatDate(data['caughtAt']),
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
