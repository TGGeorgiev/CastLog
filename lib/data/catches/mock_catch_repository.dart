import 'dart:math';

import 'catch_repository.dart';

class MockCatchRepository implements CatchRepository {
  MockCatchRepository({int seed = 42}) {
    _items = _generate(seed: seed, count: 80);
  }

  late final List<CatchItem> _items;

  @override
  bool get isDemoMode => true;

  @override
  String? get currentUserId => 'demo_user_1';

  static List<CatchItem> _generate({required int seed, required int count}) {
    final r = Random(seed);

    const species = ['Carp', 'Pike', 'Perch', 'Catfish', 'Trout', 'Bream'];
    const locations = [
      'Local Lake',
      'River Spot',
      'Village Pond',
      'Private Water',
      'Dam Area'
    ];
    const rigs = ['Method feeder', 'Float', 'Spinning', 'Bottom rig'];
    const baits = ['Wafter', 'Corn', 'Pellet', 'Worm', 'Spinner'];

    return List.generate(count, (i) {
      final sp = species[r.nextInt(species.length)];
      final loc = locations[r.nextInt(locations.length)];
      final rig = rigs[r.nextInt(rigs.length)];
      final bait = baits[r.nextInt(baits.length)];

      final weight = (0.5 + r.nextDouble() * 9.5);
      final length = (18 + r.nextInt(75));

      final created = DateTime.now().subtract(
        Duration(
          days: r.nextInt(120),
          hours: r.nextInt(24),
          minutes: r.nextInt(60),
        ),
      );

      final caught = created.subtract(Duration(hours: r.nextInt(12)));
      final isPublic = r.nextBool();

      return CatchItem(
        id: 'demo_${i + 1}',
        uid: (i % 3 == 0) ? 'demo_user_1' : 'demo_user_${(i % 6) + 1}',
        authorName: (i % 3 == 0) ? 'Demo You' : 'Demo Angler ${(i % 6) + 1}',
        species: sp,
        isPublic: isPublic,
        visibilityGroups: const ['core', 'tackle', 'meta'],
        photoUrl: 'https://picsum.photos/seed/castlog_${i + 1}/1200/900',
        photoPath: null,
        localPhotoPath: null,
        uploadStatus: null,
        weightKg: double.parse(weight.toStringAsFixed(1)),
        lengthCm: length,
        location: loc,
        rig: rig,
        groundbait: r.nextBool() ? 'Fishmeal mix' : '',
        bait: bait,
        caughtAt: caught,
        createdAt: created,
        sharedAt: isPublic ? created.add(Duration(minutes: r.nextInt(200))) : null,
      );
    });
  }

  @override
  Future<CatchPage> fetchPublicCatches({required int limit, Object? cursor}) async {
    final feed = _items.where((c) => c.isPublic).toList()
      ..sort((a, b) {
        final ad = a.sharedAt ?? a.createdAt ?? DateTime(0);
        final bd = b.sharedAt ?? b.createdAt ?? DateTime(0);
        return bd.compareTo(ad);
      });

    final start = (cursor is int) ? cursor : 0;
    final end = (start + limit).clamp(0, feed.length);

    final slice = feed.sublist(start, end);
    final hasMore = end < feed.length;
    final nextCursor = hasMore ? end : null;

    await Future<void>.delayed(const Duration(milliseconds: 180));
    return CatchPage(items: slice, nextCursor: nextCursor, hasMore: hasMore);
  }

  @override
  Future<List<CatchItem>> fetchMyCatches({
    required CatchSortKey sort,
    required bool descending,
    int? limit,
  }) async {
    final uid = currentUserId!;
    final mine = _items.where((c) => c.uid == uid).toList();

    int cmp(CatchItem a, CatchItem b) {
      switch (sort) {
        case CatchSortKey.createdAt:
          final ad = a.createdAt ?? a.caughtAt ?? DateTime(0);
          final bd = b.createdAt ?? b.caughtAt ?? DateTime(0);
          return ad.compareTo(bd);
        case CatchSortKey.weightKg:
          final an = a.weightKg ?? -1;
          final bn = b.weightKg ?? -1;
          return an.compareTo(bn);
        case CatchSortKey.lengthCm:
          final an = a.lengthCm ?? -1;
          final bn = b.lengthCm ?? -1;
          return an.compareTo(bn);
      }
    }

    mine.sort((a, b) => descending ? -cmp(a, b) : cmp(a, b));
    final out = (limit != null && limit > 0) ? mine.take(limit).toList() : mine;

    await Future<void>.delayed(const Duration(milliseconds: 140));
    return out;
  }

  @override
  Future<void> deleteCatch({required String catchId}) async {
    _items.removeWhere((c) => c.id == catchId);
    await Future<void>.delayed(const Duration(milliseconds: 120));
  }

  @override
  Future<CatchItem?> fetchCatchById({required String catchId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    try {
      return _items.firstWhere((c) => c.id == catchId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> resolvePhotoUrl({String? photoUrl, String? photoPath}) async {
    if (photoUrl != null && photoUrl.trim().isNotEmpty) return photoUrl.trim();
    return null;
  }

  @override
  Future<String> resolveAuthorName({required String uid, String? authorName}) async {
    final n = (authorName ?? '').trim();
    return n.isNotEmpty ? n : 'Angler';
  }

  @override
  Future<List<String>> fetchMyFeedDisplayGroups() async {
    return const ['core', 'tackle', 'meta'];
  }

  @override
  Future<String> upsertCatch({
    String? catchId,
    required CatchDraft draft,
    required bool makePublic,
    required bool previousIsPublic,
  }) async {
    final now = DateTime.now();
    final uid = currentUserId!;
    final id = (catchId != null && catchId.isNotEmpty)
        ? catchId
        : 'demo_new_${now.millisecondsSinceEpoch}';

    final existingIndex = _items.indexWhere((c) => c.id == id);
    final existing = existingIndex >= 0 ? _items[existingIndex] : null;

    final local = (draft.localImagePath ?? '').trim();
    final hasLocal = local.isNotEmpty;

    final photoUrl = hasLocal
        ? null
        : (existing?.photoUrl ??
            draft.existingPhotoUrl ??
            'https://picsum.photos/seed/castlog_${now.millisecondsSinceEpoch}/1200/900');

    final sharedAt = makePublic ? (previousIsPublic ? existing?.sharedAt : now) : null;

    final item = CatchItem(
      id: id,
      uid: uid,
      authorName: 'Demo You',
      species: draft.species.trim(),
      isPublic: makePublic,
      visibilityGroups: makePublic ? const ['core', 'tackle', 'meta'] : const ['core'],
      photoUrl: photoUrl,
      photoPath: null,
      localPhotoPath: hasLocal ? local : existing?.localPhotoPath,
      uploadStatus: null,
      weightKg: draft.weightKg,
      lengthCm: draft.lengthCm,
      location: draft.location,
      rig: draft.rig,
      groundbait: draft.groundbait,
      bait: draft.bait,
      caughtAt: draft.caughtAt,
      createdAt: existing?.createdAt ?? now,
      sharedAt: sharedAt,
    );

    if (existingIndex >= 0) {
      _items[existingIndex] = item;
    } else {
      _items.insert(0, item);
    }

    await Future<void>.delayed(const Duration(milliseconds: 120));
    return id;
  }

  @override
  Future<void> processUploadQueue() async {
    // Demo: no-op
  }
}