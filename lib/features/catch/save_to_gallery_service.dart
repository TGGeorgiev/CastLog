// lib/save_to_gallery_service.dart
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:native_exif/native_exif.dart';


enum SaveToGalleryResult {
  success,
  permissionDenied,
  photoUnavailableOffline,
  failed,
}

class SaveToGalleryService {
  SaveToGalleryService._();

  static final SaveToGalleryService instance = SaveToGalleryService._();

  /// Saves a catch photo to the device Gallery (MediaStore on Android),
  /// and ensures it appears in Google Photos "Pictures/Photos" timeline
  /// by writing EXIF date taken before saving.
  ///
  /// Priority:
  /// 1) localPath if available and file exists (offline-safe)
  /// 2) download from photoUrl into temp file, write EXIF, then save
  ///
  /// [takenAt] should ideally be the catch's caughtAt date.
  /// Fallback is DateTime.now().
  Future<SaveToGalleryResult> savePhoto({
    required BuildContext context,
    required String fileNameBase,
    required String? localPath,
    required String? photoUrl,
    required DateTime? takenAt,
  }) async {
    // l10n kept for consistency; this service returns enum results.

    final effectiveTakenAt = (takenAt ?? DateTime.now()).toLocal();

    // 1) Local-first
    final localFile = _safeFileFromPath(localPath);
    if (localFile != null) {
      Directory? tmpDir;
      try {
        // Work on a temp copy so we never mutate the app’s original file.
        final ext = _guessExtFromPath(localFile.path);
        tmpDir = await Directory.systemTemp.createTemp('castlog_exif_');
        final tmpFile = File('${tmpDir.path}/$fileNameBase$ext');
        await tmpFile.writeAsBytes(await localFile.readAsBytes(), flush: true);

        await _writeDateTakenExif(
          imagePath: tmpFile.path,
          takenAtLocal: effectiveTakenAt,
        );

        final bytes = await tmpFile.readAsBytes();
        final result = await _saveBytesToGallery(
          bytes: bytes,
          fileNameBase: fileNameBase,
          ext: ext,
        );

        _cleanupTempLater(tmpDir);
        return result;
      } catch (e) {
        final msg = e.toString().toLowerCase();
        if (msg.contains('permission')) {
          return SaveToGalleryResult.permissionDenied;
        }
        return SaveToGalleryResult.failed;
      }
    }

    // 2) Remote
    final url = (photoUrl ?? '').trim();
    if (url.isEmpty) return SaveToGalleryResult.failed;

    Directory? tmpDir;
    try {
      final download =
          await _downloadToTempFile(url: url, fileNameBase: fileNameBase);
      tmpDir = download.tmpDir;

      await _writeDateTakenExif(
        imagePath: download.file.path,
        takenAtLocal: effectiveTakenAt,
      );

      final bytes = await download.file.readAsBytes();

      // ✅ Single source-of-truth:
      // _downloadToTempFile already created the file with the correct extension,
      // so take it from the actual file path (no dead code / analyzer warnings).
      final ext = _guessExtFromPath(download.file.path);

      final result = await _saveBytesToGallery(
        bytes: bytes,
        fileNameBase: fileNameBase,
        ext: ext,
      );

      _cleanupTempLater(tmpDir);
      return result;
    } on SocketException {
      return SaveToGalleryResult.photoUnavailableOffline;
    } on TimeoutException {
      return SaveToGalleryResult.photoUnavailableOffline;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('permission')) {
        return SaveToGalleryResult.permissionDenied;
      }
      return SaveToGalleryResult.failed;
    }
  }

  File? _safeFileFromPath(String? path) {
    final p = (path ?? '').trim();
    if (p.isEmpty) return null;

    final f = File(p);
    if (!f.existsSync()) return null;

    try {
      final stat = f.statSync();
      if (stat.type != FileSystemEntityType.file) return null;
    } catch (_) {
      return null;
    }

    return f;
  }

  /// Writes EXIF date/time tags in a format Google Photos understands.
  ///
  /// Uses native_exif API: Exif.fromPath(...), writeAttributes(...), close().
  Future<void> _writeDateTakenExif({
    required String imagePath,
    required DateTime takenAtLocal,
  }) async {
    // EXIF date format: "yyyy:MM:dd HH:mm:ss"
    final exifDate = _formatExifDate(takenAtLocal);

    final exif = await Exif.fromPath(imagePath);
    try {
      // Write a few common tags to maximize compatibility.
      // Android ExifInterface supports these keys commonly.
      await exif.writeAttributes({
        'DateTimeOriginal': exifDate,
        'DateTimeDigitized': exifDate,
        'DateTime': exifDate,
      });
    } finally {
      await exif.close();
    }
  }

  String _formatExifDate(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    final y = dt.year.toString().padLeft(4, '0');
    final m = two(dt.month);
    final d = two(dt.day);
    final hh = two(dt.hour);
    final mm = two(dt.minute);
    final ss = two(dt.second);
    return '$y:$m:$d $hh:$mm:$ss';
  }

  Future<SaveToGalleryResult> _saveBytesToGallery({
    required Uint8List bytes,
    required String fileNameBase,
    required String ext,
  }) async {
    final safeExt = _normalizeExt(ext);
    final nameWithExt = '$fileNameBase$safeExt';

    // Saving bytes preserves EXIF we just wrote into the file bytes.
    final result = await ImageGallerySaverPlus.saveImage(
      bytes,
      name: nameWithExt,
      quality: 100,
    );

    final isSuccess = _readBool(result, 'isSuccess') ?? false;
    if (isSuccess) return SaveToGalleryResult.success;

    final err =
        (_readString(result, 'errorMessage') ?? _readString(result, 'error'))
            ?.toLowerCase();
    if (err != null && err.contains('permission')) {
      return SaveToGalleryResult.permissionDenied;
    }

    return SaveToGalleryResult.failed;
  }

  bool? _readBool(dynamic map, String key) {
    if (map is Map) {
      final v = map[key];
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v.toLowerCase() == 'true';
    }
    return null;
  }

  String? _readString(dynamic map, String key) {
    if (map is Map) {
      final v = map[key];
      if (v is String) return v;
    }
    return null;
  }

  String _normalizeExt(String ext) {
    var e = ext.trim().toLowerCase();
    if (e.isEmpty) return '.jpg';
    if (!e.startsWith('.')) e = '.$e';
    if (e == '.jpg' || e == '.jpeg' || e == '.png' || e == '.webp') return e;
    return '.jpg';
  }

  String? _guessExtFromContentType(String? contentTypeRaw) {
    final ct = (contentTypeRaw ?? '').toLowerCase();
    if (ct.contains('image/png')) return '.png';
    if (ct.contains('image/webp')) return '.webp';
    if (ct.contains('image/jpeg')) return '.jpg';
    if (ct.contains('image/jpg')) return '.jpg';
    return null;
  }

  String _guessExtFromPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return '.png';
    if (lower.endsWith('.webp')) return '.webp';
    if (lower.endsWith('.jpeg')) return '.jpeg';
    if (lower.endsWith('.jpg')) return '.jpg';
    return '.jpg';
  }

  String? _guessExtFromUrl(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('.png')) return '.png';
    if (lower.contains('.webp')) return '.webp';
    if (lower.contains('.jpeg')) return '.jpeg';
    if (lower.contains('.jpg')) return '.jpg';
    return null;
  }

  void _cleanupTempLater(Directory? dir) {
    if (dir == null) return;
    Future<void>.delayed(const Duration(seconds: 10), () async {
      try {
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      } catch (_) {
        // ignore
      }
    });
  }

  Future<_DownloadedTempFile> _downloadToTempFile({
    required String url,
    required String fileNameBase,
  }) async {
    final tmpDir = await Directory.systemTemp.createTemp('castlog_download_');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);

    try {
      final uri = Uri.parse(url);
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 12));
      final res = await req.close().timeout(const Duration(seconds: 20));

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}', uri: uri);
      }

      final contentType = res.headers.value(HttpHeaders.contentTypeHeader);

      // Extension chosen here determines the temp file name.
      final ext =
          _guessExtFromContentType(contentType) ?? _guessExtFromUrl(url) ?? '.jpg';

      final file = File('${tmpDir.path}/$fileNameBase$ext');

      final bytes =
          await _readAllBytes(res).timeout(const Duration(seconds: 25));
      await file.writeAsBytes(bytes, flush: true);

      return _DownloadedTempFile(
        file: file,
        tmpDir: tmpDir,
        contentType: contentType,
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<List<int>> _readAllBytes(HttpClientResponse res) async {
    final completer = Completer<List<int>>();
    final contents = <int>[];

    res.listen(
      contents.addAll,
      onDone: () => completer.complete(contents),
      onError: (e) => completer.completeError(e),
      cancelOnError: true,
    );

    return completer.future;
  }
}

class _DownloadedTempFile {
  _DownloadedTempFile({
    required this.file,
    required this.tmpDir,
    required this.contentType,
  });

  final File file;
  final Directory tmpDir;
  final String? contentType;
}
