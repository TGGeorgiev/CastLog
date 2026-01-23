import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

enum SaveToGalleryResult {
  success,
  permissionDenied,
  photoUnavailableOffline,
  failed,
}

class SaveToGalleryService {
  SaveToGalleryService._();
  static final SaveToGalleryService instance = SaveToGalleryService._();

  static const Duration _saveTimeout = Duration(seconds: 15);
  static const Duration _netConnectTimeout = Duration(seconds: 10);
  static const Duration _netReadTimeout = Duration(seconds: 15);

  Future<T> _withTimeout<T>(Future<T> future, Duration timeout) {
    return Future.any(<Future<T>>[
      future,
      Future<T>.delayed(
        timeout,
        () => throw TimeoutException('Operation timed out'),
      ),
    ]);
  }

  Future<SaveToGalleryResult> savePhoto({
    required BuildContext context,
    required String fileNameBase,
    String? localPath,
    String? photoUrl,
  }) async {
    final l10n = AppLocalizations.of(context)!;

    // Android legacy devices (<= Android 9) need runtime storage permission.
    // Android 10+ typically does not, but requesting here is safe and we handle denial.
    if (Platform.isAndroid) {
      final status = await Permission.storage.status;
      if (!status.isGranted) {
        final requested = await Permission.storage.request();
        if (!requested.isGranted) {
          return SaveToGalleryResult.permissionDenied;
        }
      }
    }

    Uint8List bytes;

    // Local-first
    if (localPath != null && localPath.trim().isNotEmpty) {
      final file = File(localPath);
      if (await file.exists()) {
        bytes = await file.readAsBytes();
      } else {
        try {
          bytes = await _downloadBytesOrFail(photoUrl: photoUrl);
        } on _PhotoUnavailableOfflineException {
          return SaveToGalleryResult.photoUnavailableOffline;
        }
      }
    } else {
      try {
        bytes = await _downloadBytesOrFail(photoUrl: photoUrl);
      } on _PhotoUnavailableOfflineException {
        return SaveToGalleryResult.photoUnavailableOffline;
      }
    }

    // Save to Gallery / Photos
    final name = '${fileNameBase}_${DateTime.now().millisecondsSinceEpoch}';

    try {
      // image_gallery_saver_plus API (fork that works with modern AGP)
      final saveFuture = ImageGallerySaverPlus.saveImage(
        bytes,
        name: name,
        quality: 95,
      );

      final dynamic result = await _withTimeout<dynamic>(
        Future<dynamic>.value(saveFuture),
        _saveTimeout,
      );

      final dynamic isSuccess = (result is Map)
          ? (result['isSuccess'] ?? result['success'])
          : null;

      if (isSuccess == true) return SaveToGalleryResult.success;

      // Keep l10n referenced (future-proof)
      // ignore: unused_local_variable
      final String _ = l10n.appTitle;

      return SaveToGalleryResult.failed;
    } on TimeoutException {
      return SaveToGalleryResult.failed;
    } catch (_) {
      return SaveToGalleryResult.failed;
    }
  }

  Future<Uint8List> _downloadBytesOrFail({required String? photoUrl}) async {
    if (photoUrl == null || photoUrl.trim().isEmpty) {
      throw _PhotoUnavailableOfflineException();
    }

    final uri = Uri.parse(photoUrl);
    final client = HttpClient()..connectionTimeout = _netConnectTimeout;

    try {
      final request = await _withTimeout<HttpClientRequest>(
        client.getUrl(uri),
        _netConnectTimeout,
      );

      final response = await _withTimeout<HttpClientResponse>(
        request.close(),
        _netReadTimeout,
      );

      if (response.statusCode != 200) {
        throw HttpException('HTTP ${response.statusCode}');
      }

      final bytes = await _withTimeout<Uint8List>(
        _consolidateBytes(response),
        _netReadTimeout,
      );

      return bytes;
    } on TimeoutException {
      throw _PhotoUnavailableOfflineException();
    } on SocketException {
      throw _PhotoUnavailableOfflineException();
    } finally {
      client.close(force: true);
    }
  }

  Future<Uint8List> _consolidateBytes(HttpClientResponse response) async {
    final completer = Completer<Uint8List>();
    final contents = <int>[];

    response.listen(
      (data) => contents.addAll(data),
      onDone: () => completer.complete(Uint8List.fromList(contents)),
      onError: (e) => completer.completeError(e),
      cancelOnError: true,
    );

    return completer.future;
  }
}

class _PhotoUnavailableOfflineException implements Exception {}
