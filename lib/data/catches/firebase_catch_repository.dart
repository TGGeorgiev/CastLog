import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import 'catch_repository.dart';
import '../../features/catch/upload_queue_service.dart';

class FirebaseCatchRepository implements CatchRepository {
  FirebaseCatchRepository({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  final FirebaseAuth _auth;

  @override
  bool get isDemoMode => false;

  @override
  String? get currentUserId => _auth.currentUser?.uid;

  Query<Map<String, dynamic>> _feedQuery(int limit) {
    return _firestore
        .collection('catches')
        .where('isPublic', isEqualTo: true)
        .orderBy('sharedAt', descending: true)
        .limit(limit);
  }

  @override
  Future<CatchPage> fetchPublicCatches({required int limit, Object? cursor}) async {
    Query<Map<String, dynamic>> q = _feedQuery(limit);

    if (cursor is DocumentSnapshot<Map<String, dynamic>>) {
      q = q.startAfterDocument(cursor);
    }

    final snap = await q.get(const GetOptions(source: Source.serverAndCache));

    final items = snap.docs.map(_mapDoc).toList();
    final hasMore = snap.docs.length == limit;
    final nextCursor = snap.docs.isNotEmpty ? snap.docs.last : cursor;

    return CatchPage(items: items, nextCursor: nextCursor, hasMore: hasMore);
  }

  @override
  Future<List<CatchItem>> fetchMyCatches({
    required CatchSortKey sort,
    required bool descending,
    int? limit,
  }) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return const [];

    Query<Map<String, dynamic>> q =
        _firestore.collection('catches').where('uid', isEqualTo: uid);

    switch (sort) {
      case CatchSortKey.createdAt:
        q = q.orderBy('createdAt', descending: descending);
        break;
      case CatchSortKey.weightKg:
        q = q.orderBy('weightKg', descending: descending);
        break;
      case CatchSortKey.lengthCm:
        q = q.orderBy('lengthCm', descending: descending);
        break;
    }

    if (limit != null && limit > 0) q = q.limit(limit);

    final snap = await q.get(const GetOptions(source: Source.serverAndCache));
    return snap.docs.map(_mapDoc).toList();
  }

  @override
  Future<void> deleteCatch({required String catchId}) async {
    await _firestore.collection('catches').doc(catchId).delete();
  }

  @override
  Future<CatchItem?> fetchCatchById({required String catchId}) async {
    final snap = await _firestore
        .collection('catches')
        .doc(catchId)
        .get(const GetOptions(source: Source.serverAndCache));

    final data = snap.data();
    if (data == null) return null;
    return _mapRaw(catchId, data);
  }

  CatchItem _mapDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    return _mapRaw(d.id, d.data());
  }

  CatchItem _mapRaw(String id, Map<String, dynamic> data) {
    DateTime? dtFrom(dynamic v) {
      if (v is Timestamp) return v.toDate();
      return null;
    }

    String? strOrNull(dynamic v) {
      final s = (v ?? '').toString().trim();
      return s.isEmpty ? null : s;
    }

    double? numToDouble(dynamic v) {
      if (v is num) return v.toDouble();
      return null;
    }

    int? numToInt(dynamic v) {
      if (v is num) return v.round();
      return null;
    }

    List<String> groups() {
      final raw = data['visibilityGroups'];
      if (raw is List) return raw.whereType<String>().toList();
      return const ['core'];
    }

    return CatchItem(
      id: id,
      uid: (data['uid'] ?? '').toString(),
      authorName: strOrNull(data['authorName']),
      species: (data['species'] ?? '').toString().trim(),
      isPublic: data['isPublic'] == true,
      visibilityGroups: groups(),
      photoUrl: strOrNull(data['photoUrl']),
      photoPath: strOrNull(data['photoPath']),
      localPhotoPath: strOrNull(data['localPhotoPath']) ??
          strOrNull(data['photoLocalPath']) ??
          strOrNull(data['photoFilePath']) ??
          strOrNull(data['localPath']),
      uploadStatus: strOrNull(data['uploadStatus']),
      weightKg: numToDouble(data['weightKg']),
      lengthCm: numToInt(data['lengthCm']),
      location: strOrNull(data['location']),
      rig: strOrNull(data['rig']),
      groundbait: strOrNull(data['groundbait']),
      bait: strOrNull(data['bait']),
      caughtAt: dtFrom(data['caughtAt']),
      createdAt: dtFrom(data['createdAt']),
      sharedAt: dtFrom(data['sharedAt']),
    );
  }

  @override
  Future<String?> resolvePhotoUrl({String? photoUrl, String? photoPath}) async {
    if (photoUrl != null && photoUrl.isNotEmpty) return photoUrl;
    if (photoPath == null || photoPath.isEmpty) return null;

    try {
      return await _storage.ref(photoPath).getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String> resolveAuthorName({required String uid, String? authorName}) async {
    final direct = (authorName ?? '').trim();
    if (direct.isNotEmpty) return direct;

    final safeUid = uid.trim();
    if (safeUid.isEmpty) return 'Angler';

    try {
      final snap = await _firestore.collection('publicProfiles').doc(safeUid).get();
      final name = (snap.data()?['displayName'] ?? '').toString().trim();
      if (name.isNotEmpty) return name;

      final current = _auth.currentUser;
      if (current != null && current.uid == safeUid) {
        final authName = (current.displayName ?? '').toString().trim();
        if (authName.isNotEmpty) return authName;
      }
    } catch (_) {}

    return 'Angler';
  }

  @override
  Future<List<String>> fetchMyFeedDisplayGroups() async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) return const ['core'];

    try {
      final snap = await _firestore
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

  String _fallbackDisplayName() {
    final u = _auth.currentUser;
    if (u == null) return 'Angler';
    final dn = (u.displayName ?? '').trim();
    if (dn.isNotEmpty) return dn;
    final em = (u.email ?? '').trim();
    if (em.isNotEmpty) return em.split('@').first;
    return 'Angler';
  }

  @override
  Future<String> upsertCatch({
    String? catchId,
    required CatchDraft draft,
    required bool makePublic,
    required bool previousIsPublic,
  }) async {
    final uid = currentUserId;
    if (uid == null || uid.isEmpty) {
      throw Exception('Not signed in');
    }

    final visibilityGroups =
        makePublic ? await fetchMyFeedDisplayGroups() : null;

    final ref = (catchId != null && catchId.isNotEmpty)
        ? _firestore.collection('catches').doc(catchId)
        : _firestore.collection('catches').doc();

    final id = ref.id;

    final data = <String, dynamic>{
      'uid': uid,
      'species': draft.species.trim().isEmpty ? null : draft.species.trim(),
      'weightKg': draft.weightKg,
      'lengthCm': draft.lengthCm,
      'rig': (draft.rig ?? '').trim().isEmpty ? null : (draft.rig ?? '').trim(),
      'groundbait': (draft.groundbait ?? '').trim().isEmpty
          ? null
          : (draft.groundbait ?? '').trim(),
      'bait': (draft.bait ?? '').trim().isEmpty ? null : (draft.bait ?? '').trim(),
      'location': (draft.location ?? '').trim().isEmpty
          ? null
          : (draft.location ?? '').trim(),
      'caughtAt': Timestamp.fromDate(draft.caughtAt),
      'isPublic': makePublic,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (makePublic) {
      data['visibilityGroups'] = visibilityGroups;
      data['authorName'] = _fallbackDisplayName();
    } else {
      data['visibilityGroups'] = FieldValue.delete();
      data['authorName'] = FieldValue.delete();
    }

    // sharedAt transition logic:
    if (makePublic && !previousIsPublic) {
      data['sharedAt'] = FieldValue.serverTimestamp();
    } else if (!makePublic && previousIsPublic) {
      data['sharedAt'] = FieldValue.delete();
    }

    if (catchId == null || catchId.isEmpty) {
      data['createdAt'] = FieldValue.serverTimestamp();
      data['hasPhoto'] = false;
      data['photoPath'] = null;
      data['photoUrl'] = null;
      data['uploadStatus'] = 'pending';
      await ref.set(data);
    } else {
      await ref.update(data);
    }

    // Photo upload flow via queue if a new local image is provided.
    final chosen = (draft.localImagePath ?? '').trim();
    if (chosen.isNotEmpty) {
      final persisted = await UploadQueueService.instance.persistImageToAppDir(
        catchId: id,
        sourcePath: chosen,
      );

      await UploadQueueService.instance.enqueue(
        catchId: id,
        localPath: persisted,
      );

      await ref.update({
        'uploadStatus': 'pending',
        'lastUploadError': FieldValue.delete(),
        'hasPhoto': false,
        'photoUrl': null,
        'photoPath': null,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      UploadQueueService.instance.processQueue();
    }

    return id;
  }

  @override
  Future<void> processUploadQueue() async {
    await UploadQueueService.instance.processQueue();
  }
}