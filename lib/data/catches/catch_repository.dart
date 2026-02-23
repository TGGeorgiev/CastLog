import 'package:flutter/widgets.dart';

enum CatchSortKey {
  createdAt,
  weightKg,
  lengthCm,
}

@immutable
class CatchItem {
  const CatchItem({
    required this.id,
    required this.uid,
    required this.species,
    required this.isPublic,
    required this.visibilityGroups,
    this.authorName,
    this.photoUrl,
    this.photoPath,
    this.localPhotoPath,
    this.uploadStatus,
    this.weightKg,
    this.lengthCm,
    this.location,
    this.rig,
    this.groundbait,
    this.bait,
    this.caughtAt,
    this.createdAt,
    this.sharedAt,
  });

  final String id;
  final String uid;

  final String species;
  final bool isPublic;

  final List<String> visibilityGroups;

  final String? authorName;

  final String? photoUrl;
  final String? photoPath;

  final String? localPhotoPath;
  final String? uploadStatus;

  final double? weightKg;
  final int? lengthCm;

  final String? location;

  final String? rig;
  final String? groundbait;
  final String? bait;

  final DateTime? caughtAt;
  final DateTime? createdAt;
  final DateTime? sharedAt;
}

@immutable
class CatchPage {
  const CatchPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });

  final List<CatchItem> items;
  final Object? nextCursor;
  final bool hasMore;
}

@immutable
class CatchDraft {
  const CatchDraft({
    required this.species,
    required this.caughtAt,
    this.weightKg,
    this.lengthCm,
    this.rig,
    this.groundbait,
    this.bait,
    this.location,
    this.localImagePath,
    this.existingPhotoUrl,
  });

  final String species;
  final DateTime caughtAt;

  final double? weightKg;
  final int? lengthCm;

  final String? rig;
  final String? groundbait;
  final String? bait;
  final String? location;

  /// When user picks/takes a new photo (local path).
  final String? localImagePath;

  /// Used on edit if there's an existing remote photo.
  final String? existingPhotoUrl;
}

abstract class CatchRepository {
  bool get isDemoMode;

  /// Null if not signed in (Firebase mode). Demo returns a stable uid.
  String? get currentUserId;

  // FEED
  Future<CatchPage> fetchPublicCatches({required int limit, Object? cursor});

  // MY CATCHES
  Future<List<CatchItem>> fetchMyCatches({
    required CatchSortKey sort,
    required bool descending,
    int? limit,
  });

  Future<void> deleteCatch({required String catchId});

  Future<CatchItem?> fetchCatchById({required String catchId});

  Future<String?> resolvePhotoUrl({String? photoUrl, String? photoPath});

  Future<String> resolveAuthorName({required String uid, String? authorName});

  /// In Firebase mode reads `users/{uid}.feedDisplayGroups`.
  /// Demo returns default.
  Future<List<String>> fetchMyFeedDisplayGroups();

  /// Create or update a catch.
  /// - If `catchId` is null => create new catch and return id
  /// - If non-null => update existing
  ///
  /// `previousIsPublic` is used to apply sharedAt transition logic:
  /// - private -> public: set sharedAt now
  /// - public -> private: delete sharedAt
  Future<String> upsertCatch({
    String? catchId,
    required CatchDraft draft,
    required bool makePublic,
    required bool previousIsPublic,
  });

  /// Process upload queue (Firebase mode). Demo: no-op.
  Future<void> processUploadQueue();
}

class CatchRepositoryScope extends InheritedWidget {
  const CatchRepositoryScope({
    super.key,
    required this.repository,
    required super.child,
  });

  final CatchRepository repository;

  static CatchRepository of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<CatchRepositoryScope>();
    assert(w != null, 'CatchRepositoryScope not found in widget tree');
    return w!.repository;
  }

  @override
  bool updateShouldNotify(CatchRepositoryScope oldWidget) =>
      repository != oldWidget.repository;
}