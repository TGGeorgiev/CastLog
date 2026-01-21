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

  Future<String> _queueKey() async => _prefsKey;

  /// Copy the image into app storage so it won't disappear.
  /// Returns the new local path.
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
    final target = File(targetPath);

    await src.copy(targetPath);
    return target.path;
  }

  Future<Map<String, String>> _loadQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(await _queueKey());
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
  }

  Future<void> _saveQueue(Map<String, String> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(await _queueKey(), jsonEncode(queue));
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
  /// Safe to call often (app start, My Catches open, manual retry).
  Future<void> processQueue() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final queue = await _loadQueue();
    if (queue.isEmpty) return;

    final entries = queue.entries.toList();

    for (final e in entries) {
      await _processSingle(
        uid: user.uid,
        catchId: e.key,
        localPath: e.value,
      );
    }
  }

  Future<void> _processSingle({
    required String uid,
    required String catchId,
    required String localPath,
  }) async {
    final file = File(localPath);
    final docRef =
        FirebaseFirestore.instance.collection('catches').doc(catchId);

    // If local file missing -> mark failed + remove from queue
    if (!await file.exists()) {
      await docRef.update({
        'uploadStatus': 'failed',
        'lastUploadError': 'Local photo missing on device',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await remove(catchId);
      return;
    }

    // Mark pending
    await docRef.update({
      'uploadStatus': 'pending',
      'lastUploadError': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    final photoPath = 'users/$uid/catches/$catchId.jpg';
    final storageRef = FirebaseStorage.instance.ref(photoPath);

    try {
      final snap = await storageRef.putFile(
        file,
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final url = await snap.ref.getDownloadURL();

      await docRef.update({
        'photoPath': photoPath,
        'photoUrl': url,
        'hasPhoto': true,
        'uploadStatus': 'uploaded',
        'uploadedAt': FieldValue.serverTimestamp(),
        'lastUploadError': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Clean up local file + remove from queue
      try {
        await file.delete();
      } catch (_) {}
      await remove(catchId);
    } catch (e) {
      // Keep in queue, mark failed for UI
      await docRef.update({
        'uploadStatus': 'failed',
        'lastUploadError': e.toString(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }
}
