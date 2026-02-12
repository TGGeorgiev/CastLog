import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'package:fishlog_app/l10n_gen/app_localizations.dart';

class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({super.key});

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  final ImagePicker _picker = ImagePicker();

  List<CameraDescription> _cameras = const [];
  CameraController? _controller;

  bool _initializing = true;
  bool _takingPhoto = false;

  FlashMode _flashMode = FlashMode.off;
  int _cameraIndex = 0;

  // When a photo is taken, we go to preview mode instead of popping immediately.
  String? _capturedPath;

  bool get _isPreview => _capturedPath != null && _capturedPath!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      setState(() => _initializing = true);

      final cams = await availableCameras();
      if (!mounted) return;

      if (cams.isEmpty) {
        setState(() => _initializing = false);
        return;
      }

      // Prefer back camera if available
      final backIndex =
          cams.indexWhere((c) => c.lensDirection == CameraLensDirection.back);

      _cameras = cams;
      _cameraIndex = backIndex >= 0 ? backIndex : 0;

      await _startController(_cameras[_cameraIndex]);
    } catch (_) {
      if (!mounted) return;
      setState(() => _initializing = false);
    }
  }

  Future<void> _startController(CameraDescription camera) async {
    final old = _controller;
    _controller = null;
    await old?.dispose();

    final ctrl = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    _controller = ctrl;
    await ctrl.initialize();
    await ctrl.setFlashMode(_flashMode);

    // ✅ Critical: Force captured JPEG to be portrait-upright (no EXIF reliance, no guessing)
    try {
      await ctrl.lockCaptureOrientation(DeviceOrientation.portraitUp);
    } catch (_) {
      // Some devices may not support it; preview will still work but might rotate.
      // (If this happens, tell me your device model and Android version.)
    }

    if (!mounted) return;
    setState(() => _initializing = false);
  }

  Future<void> _toggleFlash() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    final next = (_flashMode == FlashMode.off) ? FlashMode.auto : FlashMode.off;
    try {
      await ctrl.setFlashMode(next);
      if (!mounted) return;
      setState(() => _flashMode = next);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;

    final nextIndex = (_cameraIndex + 1) % _cameras.length;
    _cameraIndex = nextIndex;

    setState(() => _initializing = true);
    await _startController(_cameras[_cameraIndex]);
  }

  Future<void> _takePhoto() async {
    final l10n = AppLocalizations.of(context)!;

    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (_takingPhoto) return;

    try {
      setState(() => _takingPhoto = true);

      final file = await ctrl.takePicture();
      if (!mounted) return;

      // ✅ Go to preview mode (do NOT pop yet)
      setState(() => _capturedPath = file.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cameraTakePhotoFailed)),
      );
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  Future<void> _pickFromGallery() async {
    final l10n = AppLocalizations.of(context)!;

    try {
      final xfile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (xfile == null) return;

      if (!mounted) return;
      // ✅ Gallery selection goes straight to details screen
      Navigator.of(context).pop<String>(xfile.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.galleryOpenFailed)),
      );
    }
  }

  void _retake() {
    setState(() => _capturedPath = null);
  }

  void _continue() {
    final path = _capturedPath;
    if (path == null || path.isEmpty) return;
    Navigator.of(context).pop<String>(path);
  }

  @override
  void dispose() {
    // Best-effort unlock (no await in dispose)
    try {
      _controller?.unlockCaptureOrientation();
    } catch (_) {}
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildPreview(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final path = _capturedPath!;

    return Stack(
      children: [
        // ✅ Phase 2: FULL IMAGE + contain + black bars
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: Center(
              child: Image.file(
                File(path),
                fit: BoxFit.contain, // ✅ no crop, letterbox
              ),
            ),
          ),
        ),

        // Top close
        Positioned(
          left: 12,
          top: 8,
          child: SafeArea(
            bottom: false,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop<String?>(null),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ),
        ),

        // Bottom buttons
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _retake,
                    icon: const Icon(Icons.refresh),
                    label: Text(l10n.retake),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _continue,
                    icon: const Icon(Icons.check),
                    label: Text(l10n.commonContinue),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCamera(BuildContext context) {
    final ctrl = _controller;

    if (ctrl == null || !ctrl.value.isInitialized) {
      final l10n = AppLocalizations.of(context)!;
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(l10n.cameraTitle),
        ),
        body: SafeArea(
          child: Center(
            child: Text(
              l10n.cameraNotAvailable,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      );
    }

    return Stack(
      children: [
        // Phase 1: camera preview (cover/cropped allowed)
        Positioned.fill(
          child: FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: ctrl.value.previewSize?.height ?? 1,
              height: ctrl.value.previewSize?.width ?? 1,
              child: CameraPreview(ctrl),
            ),
          ),
        ),

        // Top controls
        Positioned(
          left: 12,
          right: 12,
          top: 8,
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop<String?>(null),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
                const Spacer(),
                IconButton(
                  onPressed: _toggleFlash,
                  icon: Icon(
                    _flashMode == FlashMode.auto
                        ? Icons.flash_auto
                        : Icons.flash_off,
                    color: Colors.white,
                  ),
                ),
                if (_cameras.length > 1)
                  IconButton(
                    onPressed: _switchCamera,
                    icon: const Icon(Icons.cameraswitch, color: Colors.white),
                  ),
              ],
            ),
          ),
        ),

        // Bottom controls
        Positioned(
          left: 0,
          right: 0,
          bottom: 18,
          child: SafeArea(
            top: false,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: _pickFromGallery,
                  icon: const Icon(Icons.photo_library, color: Colors.white),
                  iconSize: 34,
                ),

                GestureDetector(
                  onTap: _takingPhoto ? null : _takePhoto,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 5),
                      color: _takingPhoto ? Colors.white24 : Colors.transparent,
                    ),
                  ),
                ),

                const SizedBox(width: 54, height: 54),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: _isPreview ? _buildPreview(context) : _buildCamera(context),
    );
  }
}
