import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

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
  bool _processing = false; // New: for showing processing state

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

    // Note: We DON'T rely on lockCaptureOrientation to fix pixels.
    // Instead, we'll rotate pixels manually after capture based on device orientation.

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

  /// ✅ THE KEY METHOD: Rotate pixels to be upright based on device orientation at capture time
  Future<String> _normalizeImageOrientation(String rawImagePath, DeviceOrientation captureOrientation) async {
    // Camera sensors are typically mounted in landscape.
    // We need to rotate the pixels based on how the phone was held at capture time.
    
    int rotationDegrees = 0;
    final isBackCamera = _cameras[_cameraIndex].lensDirection == CameraLensDirection.back;
    
    print('🔄 Starting normalization...');
    print('🔄 Capture orientation: $captureOrientation');
    print('🔄 Is back camera: $isBackCamera');
    
    // Key insight: We need to know the SPECIFIC orientation (up/down/left/right)
    // MediaQuery.orientation only tells us portrait vs landscape, which is not enough!
    
    if (isBackCamera) {
      // Back camera rotation mapping (most common Android camera sensor orientation)
      switch (captureOrientation) {
        case DeviceOrientation.portraitUp:
          rotationDegrees = 90;  // Normal portrait: rotate 90° clockwise
          break;
        case DeviceOrientation.portraitDown:
          rotationDegrees = 270; // Upside down portrait: rotate 270° clockwise
          break;
        case DeviceOrientation.landscapeLeft:
          rotationDegrees = 0;   // Home button on right: no rotation needed
          break;
        case DeviceOrientation.landscapeRight:
          rotationDegrees = 180; // Home button on left: rotate 180°
          break;
      }
    } else {
      // Front camera (selfie) - mirrored, different rotation mapping
      switch (captureOrientation) {
        case DeviceOrientation.portraitUp:
          rotationDegrees = 270; // Normal portrait selfie
          break;
        case DeviceOrientation.portraitDown:
          rotationDegrees = 90;  // Upside down portrait selfie
          break;
        case DeviceOrientation.landscapeLeft:
          rotationDegrees = 180; // Home button on right
          break;
        case DeviceOrientation.landscapeRight:
          rotationDegrees = 0;   // Home button on left
          break;
      }
    }

    print('🔄 Calculated rotation: $rotationDegrees degrees');

    // Load image
    final bytes = await File(rawImagePath).readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    
    if (image == null) {
      print('❌ Failed to decode image');
      return rawImagePath; // Failed to decode, return original
    }

    print('🔄 Original image size: ${image.width}x${image.height}');

    // Rotate pixels if needed
    if (rotationDegrees == 90) {
      image = img.copyRotate(image, angle: 90);
      print('✅ Rotated 90° clockwise');
    } else if (rotationDegrees == 180) {
      image = img.copyRotate(image, angle: 180);
      print('✅ Rotated 180°');
    } else if (rotationDegrees == 270) {
      image = img.copyRotate(image, angle: 270);
      print('✅ Rotated 270° clockwise');
    } else {
      print('✅ No rotation needed');
    }

    print('🔄 Final image size: ${image.width}x${image.height}');

    // Save normalized image to temp directory
    final tempDir = await getTemporaryDirectory();
    final normalizedPath = '${tempDir.path}/normalized_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final normalizedFile = File(normalizedPath);
    
    // Encode as JPEG with good quality
    final encodedBytes = img.encodeJpg(image, quality: 92);
    await normalizedFile.writeAsBytes(encodedBytes);

    print('✅ Saved normalized image: $normalizedPath');

    // Clean up original raw image
    try {
      await File(rawImagePath).delete();
    } catch (_) {
      // Ignore cleanup errors
    }

    return normalizedPath;
  }

  Future<void> _takePhoto() async {
    final l10n = AppLocalizations.of(context)!;

    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (_takingPhoto || _processing) return;

    try {
      setState(() => _takingPhoto = true);

      // ✅ CRITICAL: Capture the EXACT device orientation at this moment
      final captureOrientation = ctrl.value.deviceOrientation;
      
      // DEBUG: Print what we're getting
      print('📱 Camera device orientation: $captureOrientation');
      print('📱 Is back camera: ${_cameras[_cameraIndex].lensDirection == CameraLensDirection.back}');
      print('📱 Sensor orientation: ${_cameras[_cameraIndex].sensorOrientation}');

      // 1) Capture raw image from camera
      final rawFile = await ctrl.takePicture();
      if (!mounted) return;
      
      print('📷 Raw image path: ${rawFile.path}');

      // 2) Show processing indicator
      setState(() {
        _takingPhoto = false;
        _processing = true;
      });

      // 3) ✅ CRITICAL: Normalize pixel orientation based on CAPTURED orientation
      final normalizedPath = await _normalizeImageOrientation(
        rawFile.path,
        captureOrientation,
      );
      if (!mounted) return;

      // 4) Go to preview mode with the NORMALIZED image
      setState(() {
        _capturedPath = normalizedPath;
        _processing = false;
      });
    } catch (e) {
      print('❌ Error taking photo: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cameraTakePhotoFailed)),
      );
      setState(() {
        _takingPhoto = false;
        _processing = false;
      });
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
    // Clean up the normalized image
    final path = _capturedPath;
    if (path != null && path.isNotEmpty) {
      try {
        File(path).delete();
      } catch (_) {}
    }
    setState(() => _capturedPath = null);
  }

  void _continue() {
    final path = _capturedPath;
    if (path == null || path.isEmpty) return;
    Navigator.of(context).pop<String>(path);
  }

  @override
  void dispose() {
    _controller?.dispose();
    
    // Clean up any captured image if user backs out
    final path = _capturedPath;
    if (path != null && path.isNotEmpty) {
      try {
        File(path).delete();
      } catch (_) {}
    }
    
    super.dispose();
  }

  Widget _buildPreview(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final path = _capturedPath!;

    return Stack(
      children: [
        // ✅ Phase 2: FULL IMAGE + contain + black bars (NO CROP)
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: Center(
              child: Image.file(
                File(path),
                fit: BoxFit.contain, // ✅ No crop, shows full image with letterboxing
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
        // Phase 1: camera preview (cover/cropped is fine for live view)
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

        // Processing overlay
        if (_processing)
          Positioned.fill(
            child: Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Processing...',
                      style: TextStyle(color: Colors.white),
                    ),
                  ],
                ),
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
                  onTap: (_takingPhoto || _processing) ? null : _takePhoto,
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 5),
                      color: (_takingPhoto || _processing) 
                          ? Colors.white24 
                          : Colors.transparent,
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