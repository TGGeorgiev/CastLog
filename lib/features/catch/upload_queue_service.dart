import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UploadQueueService {
  UploadQueueService._();
  static final UploadQueueService instance = UploadQueueService._();

  static const _prefsKey = 'catch_upload_queue_v1';

  // Tune this: shorter = faster UI, longer = more chance to upload on bad signal
  static const Duration uploadTimeout = Duration(seconds: 15);

  Future<Map<String, String>> _loadQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  Future<void> _saveQueue(Map<String, String> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(queue));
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

  /// Copy the image into app storage so it won't disappear.
  Future<String> persistImageToAppDir({
    required String catchId,
    required String sourcePath,
  }) async {
    final src = File(sourcePath);
    if (!await src.exists()) {
      throw Exception('Source image missing: $sourcePath');
    }

    final dir = await getApplicationDocumentsDirectory();
    final photosDir = Directory('${dir.path}/catch_photos');
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    final targetPath = '${photosDir.path}/$catchId.jpg';
    await src.copy(targetPath);
    return targetPath;
  }

  Future<void> enqueue({
    required String catchId,
    required String localPath,
  }) async {
    final queue = await _loadQueue();
    queue[catchId] = localPath;
    await _saveQueue(queue);
  }

  Future<void> remove(String catchId) async {
    final queue = await _loadQueue();
    queue.remove(catchId);
    await _saveQueue(queue);
  }

  /// Try upload for everything in queue.
  /// Safe to call often.
  Future<void> processQueue() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final queue = await _loadQueue();
    if (queue.isEmpty) return;

    final entries = queue.entries.toList();

    for (final e in entries) {
      // Auth might change mid-loop; re-check.
      final current = FirebaseAuth.instance.currentUser;
      if (current == null) return;

      await _processSingle(
        uid: current.uid,
        catchId: e.key,
        localPath: e.value,
      );
    }
  }

  Future<void> _safeUpdate(
    DocumentReference<Map<String, dynamic>> docRef,
    Map<String, dynamic> data,
  ) async {
    try {
      await docRef.update(data);
    } catch (_) {
      // Never crash upload loop due to rules/offline/permission.
    }
  }

  Future<void> _processSingle({
    required String uid,
    required String catchId,
    required String localPath,
  }) async {
    final file = File(localPath);
    final docRef = FirebaseFirestore.instance.collection('catches').doc(catchId);

    // 0) If signed out, stop.
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    // 1) Confirm the catch exists and belongs to the current user.
    // If it belongs to someone else, we must stop trying (permission denied is expected).
    try {
      final snap = await docRef.get(const GetOptions(source: Source.serverAndCache));
      final data = snap.data();
      final ownerUid = (data?['uid'] ?? '').toString().trim();

      if (ownerUid.isNotEmpty && ownerUid != uid) {
        // Not our catch -> remove from queue; do not touch doc (will be denied).
        await remove(catchId);
        return;
      }
    } catch (_) {
      // If we can't read the doc (rare), we still avoid crashing.
      // Keep it in queue for later.
    }

    // 2) If local file missing -> mark failed (best-effort) + remove from queue
    if (!await file.exists()) {
      await _safeUpdate(docRef, {
        'uploadStatus': 'failed',
        'lastUploadError': 'Local photo missing on device',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await remove(catchId);
      return;
    }

    // 3) Mark pending (best-effort)
    await _safeUpdate(docRef, {
      'uploadStatus': 'pending',
      'lastUploadError': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // 4) Upload to Storage
    final photoPath = 'users/$uid/catches/$catchId.jpg';
    final storageRef = FirebaseStorage.instance.ref(photoPath);

    try {
      final uploadTask = storageRef.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final TaskSnapshot snap =
          await _withTimeout<TaskSnapshot>(uploadTask, uploadTimeout);

      final String url = await _withTimeout<String>(
        snap.ref.getDownloadURL(),
        uploadTimeout,
      );

      // 5) Write success back to Firestore (best-effort; if denied, still don’t crash)
      await _safeUpdate(docRef, {
        'photoPath': photoPath,
        'photoUrl': url,
        'hasPhoto': true,
        'uploadStatus': 'uploaded',
        'uploadedAt': FieldValue.serverTimestamp(),
        'lastUploadError': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // 6) Cleanup local file + remove from queue
      try {
        await file.delete();
      } catch (_) {}
      await remove(catchId);
    } on TimeoutException {
      await _safeUpdate(docRef, {
        'uploadStatus': 'failed',
        'lastUploadError': 'Upload timed out (likely offline)',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // keep in queue
    } on FirebaseException catch (e) {
      // Most common: permission denied (rules/AppCheck), unauthenticated, canceled
      await _safeUpdate(docRef, {
        'uploadStatus': 'failed',
        'lastUploadError': 'Storage error (${e.code})',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // keep in queue
    } catch (e) {
      await _safeUpdate(docRef, {
        'uploadStatus': 'failed',
        'lastUploadError': e.toString(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // keep in queue
    }
  }
}
