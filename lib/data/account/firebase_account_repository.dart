import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'account_repository.dart';

class FirebaseAccountRepository implements AccountRepository {
  FirebaseAccountRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? db,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _db = db ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  @override
  bool get isDemoMode => false;

  @override
  AccountUser? get currentUser {
    final u = _auth.currentUser;
    if (u == null) return null;

    final dn = (u.displayName ?? '').trim();
    final fallback = dn.isNotEmpty
        ? dn
        : ((u.email ?? '').trim().isNotEmpty
            ? u.email!.trim().split('@').first
            : 'User');

    return AccountUser(
      uid: u.uid,
      displayName: fallback,
      email: (u.email ?? '').trim().isEmpty ? null : u.email!.trim(),
      photoUrl: (u.photoURL ?? '').trim().isEmpty ? null : u.photoURL!.trim(),
      isDemo: false,
    );
  }

  DocumentReference<Map<String, dynamic>> _userDocRef(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _publicProfileRef(String uid) =>
      _db.collection('publicProfiles').doc(uid);

  Set<String> _feedGroupsFromDoc(Map<String, dynamic>? doc) {
    final raw = doc?['feedDisplayGroups'];
    if (raw is List) {
      return raw
          .whereType<String>()
          .toSet()
          .intersection({'core', 'tackle', 'meta'});
    }
    return {'core'};
  }

  Future<Map<String, dynamic>?> _loadUserDoc(String uid) async {
    final snap = await _userDocRef(uid)
        .get(const GetOptions(source: Source.serverAndCache));
    return snap.data();
  }

  @override
  Future<AccountSettingsData> loadSettings() async {
    final u = _auth.currentUser;
    if (u == null) {
      throw Exception('Not signed in');
    }

    final doc = await _loadUserDoc(u.uid);
    final groups = _feedGroupsFromDoc(doc);

    final userDocName = (doc?['displayName'] ?? '').toString().trim();
    final base = currentUser!;
    final mergedName =
        userDocName.isNotEmpty ? userDocName : base.displayName;

    final merged = AccountUser(
      uid: base.uid,
      displayName: mergedName,
      email: base.email,
      photoUrl: base.photoUrl,
      isDemo: false,
    );

    return AccountSettingsData(user: merged, feedGroups: groups);
  }

  @override
  Future<void> updateDisplayName(String name) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    await _userDocRef(user.uid).set(
      {
        'displayName': trimmed,
        'uid': user.uid,
        'photoURL': user.photoURL,
        'lastLogin': FieldValue.serverTimestamp(),
        'providerIds':
            user.providerData.map((p) => p.providerId).toList(),
      },
      SetOptions(merge: true),
    );

    await _publicProfileRef(user.uid).set(
      {'displayName': trimmed},
      SetOptions(merge: true),
    );

    await user.updateDisplayName(trimmed);
    await user.reload();

    final q =
        await _db.collection('catches').where('uid', isEqualTo: user.uid).get();
    if (q.docs.isNotEmpty) {
      final batch = _db.batch();
      for (final d in q.docs) {
        batch.update(d.reference, {'authorName': trimmed});
      }
      await batch.commit();
    }
  }

  @override
  Future<void> setFeedGroups(Set<String> groups) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Not signed in');

    final safe = groups.intersection({'core', 'tackle', 'meta'});

    await _userDocRef(user.uid).set(
      {'feedDisplayGroups': safe.toList()},
      SetOptions(merge: true),
    );

    final q = await _db
        .collection('catches')
        .where('uid', isEqualTo: user.uid)
        .where('isPublic', isEqualTo: true)
        .get();

    if (q.docs.isNotEmpty) {
      const chunkSize = 400;
      final docs = q.docs;

      for (var i = 0; i < docs.length; i += chunkSize) {
        final batch = _db.batch();
        final chunk = docs.sublist(
          i,
          (i + chunkSize) > docs.length ? docs.length : (i + chunkSize),
        );
        for (final d in chunk) {
          batch.update(d.reference,
              {'visibilityGroups': safe.toList()});
        }
        await batch.commit();
      }
    }
  }

  @override
  Future<void> logout() async {
    await _auth.signOut();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
  }

  @override
  Future<void> deleteAccountAndData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final catchesSnap =
        await _db.collection('catches').where('uid', isEqualTo: user.uid).get();

    for (final doc in catchesSnap.docs) {
      final data = doc.data();
      final photoPath = data['photoPath'] as String?;
      if (photoPath != null && photoPath.trim().isNotEmpty) {
        try {
          await _storage.ref(photoPath).delete();
        } catch (_) {}
      }
    }

    const chunkSize = 400;
    final docs = catchesSnap.docs;

    for (var i = 0; i < docs.length; i += chunkSize) {
      final batch = _db.batch();
      final chunk = docs.sublist(
        i,
        (i + chunkSize) > docs.length ? docs.length : (i + chunkSize),
      );
      for (final d in chunk) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }

    try {
      await _db.collection('users').doc(user.uid).delete();
    } catch (_) {}
    try {
      await _db.collection('publicProfiles').doc(user.uid).delete();
    } catch (_) {}

    await user.delete();
  }
}