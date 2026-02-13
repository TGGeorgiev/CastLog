import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:async';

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

  String? _capturedPath;
  bool get _isPreview => _capturedPath != null && _capturedPath!.isNotEmpty;
  
  // Track if current photo is from gallery (vs camera)
  bool _isFromGallery = false;

  // Zoom state for preview
  double _scale = 1.0;
  double _previousScale = 1.0;

  // Track phone orientation: portrait, landscapeLeft, or landscapeRight
  String _orientation = 'portrait'; // 'portrait', 'landscapeLeft', 'landscapeRight'
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    _initCamera();
    _startAccelerometer();
  }

  void _startAccelerometer() {
    _accelerometerSubscription = accelerometerEvents.listen((event) {
      final x = event.x;
      final y = event.y;
      
      String newOrientation;
      
      // Determine orientation based on which axis is dominant
      if (y.abs() > x.abs()) {
        // Y-axis dominant = portrait
        newOrientation = 'portrait';
      } else {
        // X-axis dominant = landscape
        // Positive X = tilted right (landscapeRight)
        // Negative X = tilted left (landscapeLeft)
        if (x > 0) {
          newOrientation = 'landscapeRight';
        } else {
          newOrientation = 'landscapeLeft';
        }
      }
      
      if (newOrientation != _orientation) {
        setState(() => _orientation = newOrientation);
        print('📱 Orientation: $_orientation (x=${x.toStringAsFixed(1)}, y=${y.toStringAsFixed(1)})');
      }
    });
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
    } catch (_) {}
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

      // Capture orientation state at this moment
      final capturedOrientation = _orientation;

      final file = await ctrl.takePicture();
      if (!mounted) return;

      // Process image (rotate if needed)
      final processedPath = await _processImage(file.path, capturedOrientation);
      
      setState(() {
        _capturedPath = processedPath;
        _isFromGallery = false; // Mark as from camera
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cameraTakePhotoFailed)),
      );
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  Future<String> _processImage(String imagePath, String orientation) async {
    final bytes = await File(imagePath).readAsBytes();
    img.Image? image = img.decodeImage(bytes);
    
    if (image == null) {
      print('❌ Failed to decode image');
      return imagePath;
    }

    print('📷 Image: ${image.width}x${image.height}');
    print('📱 Orientation: $orientation');

    int rotationDegrees = 0;

    // Determine rotation based on orientation
    if (orientation == 'landscapeLeft') {
      // Rotated left (home button on left) - need 90° rotation
      rotationDegrees = 90;
    } else if (orientation == 'landscapeRight') {
      // Rotated right (home button on right) - need 270° rotation
      rotationDegrees = 270;
    } else {
      // Portrait - no rotation
      print('✅ Portrait - no rotation');
      return imagePath;
    }

    print('🔄 Rotating $rotationDegrees°');
    
    if (rotationDegrees == 90) {
      image = img.copyRotate(image, angle: 90);
    } else if (rotationDegrees == 270) {
      image = img.copyRotate(image, angle: 270);
    }
    
    final tempDir = await getTemporaryDirectory();
    final newPath = '${tempDir.path}/rotated_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final newFile = File(newPath);
    
    await newFile.writeAsBytes(img.encodeJpg(image, quality: 92));
    
    print('✅ Saved rotated: ${image.width}x${image.height}');
    
    try {
      await File(imagePath).delete();
    } catch (_) {}
    
    return newPath;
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
      
      // Show preview of gallery photo (like camera preview)
      setState(() {
        _capturedPath = xfile.path;
        _isFromGallery = true; // Mark as from gallery
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.galleryOpenFailed)),
      );
    }
  }

  void _retake() {
    if (_isFromGallery) {
      // If from gallery, reopen gallery picker
      setState(() {
        _capturedPath = null;
        _scale = 1.0;
        _previousScale = 1.0;
        _isFromGallery = false;
      });
      // Reopen gallery
      _pickFromGallery();
    } else {
      // If from camera, go back to camera view
      setState(() {
        _capturedPath = null;
        _scale = 1.0;
        _previousScale = 1.0;
      });
    }
  }

  void _continue() {
    final path = _capturedPath;
    if (path == null || path.isEmpty) return;
    Navigator.of(context).pop<String>(path);
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildPreview(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final path = _capturedPath!;

    return Stack(
      children: [
        // Full image with pinch-to-zoom
        Positioned.fill(
          child: ColoredBox(
            color: Colors.black,
            child: GestureDetector(
              onScaleStart: (details) {
                _previousScale = _scale;
              },
              onScaleUpdate: (details) {
                setState(() {
                  _scale = (_previousScale * details.scale).clamp(1.0, 4.0);
                });
              },
              child: InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: Image.file(
                    File(path),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ),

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

        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: OutlinedButton.icon(
                      onPressed: _retake,
                      icon: const Icon(Icons.arrow_back),
                      label: Text(l10n.commonBack),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white, width: 2),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Colors.transparent,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _continue,
                    icon: const Icon(Icons.check),
                    label: Text(l10n.commonChoose),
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