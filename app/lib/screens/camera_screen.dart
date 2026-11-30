import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme.dart';
import '../widgets/empty_state.dart';
import 'photo_guide_screen.dart';
import 'preview_screen.dart';

/// What went wrong while starting the camera (null = nothing).
enum _CameraProblem { permissionDenied, permissionBlocked, noCamera, failed }

/// Live camera preview with a modern AI corner-bracket viewfinder, gallery shortcut, flash & shutter.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  _CameraProblem? _problem;
  bool _settingUp = false;
  bool _capturing = false;
  bool _flashOn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _releaseCamera();
    } else if (state == AppLifecycleState.resumed) {
      _onResumed();
    }
  }

  Future<void> _onResumed() async {
    if (_controller != null || _settingUp) return;
    switch (_problem) {
      case null:
        await _setupCamera();
      case _CameraProblem.permissionDenied:
      case _CameraProblem.permissionBlocked:
        if (await Permission.camera.isGranted) await _setupCamera();
      case _CameraProblem.noCamera:
      case _CameraProblem.failed:
        break;
    }
  }

  void _releaseCamera() {
    final controller = _controller;
    if (controller == null) return;
    if (mounted) setState(() => _controller = null);
    controller.dispose();
  }

  Future<void> _setupCamera() async {
    if (_settingUp) return;
    _settingUp = true;
    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        _showProblem(
          status.isPermanentlyDenied
              ? _CameraProblem.permissionBlocked
              : _CameraProblem.permissionDenied,
        );
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _showProblem(_CameraProblem.noCamera);
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _problem = null;
        _flashOn = false;
      });
    } on CameraException catch (error) {
      debugPrint('Camera error: ${error.code} ${error.description}');
      _showProblem(_CameraProblem.failed);
    } catch (error) {
      debugPrint('Camera setup failed: $error');
      _showProblem(_CameraProblem.failed);
    } finally {
      _settingUp = false;
    }
  }

  void _showProblem(_CameraProblem problem) {
    if (mounted) setState(() => _problem = problem);
  }

  void _retry() {
    setState(() => _problem = null);
    _setupCamera();
  }

  Future<void> _toggleFlash() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.setFlashMode(_flashOn ? FlashMode.off : FlashMode.torch);
      if (mounted) setState(() => _flashOn = !_flashOn);
    } on CameraException {
      _showMessage('Flash is not available on this camera.');
    }
  }

  Future<void> _pickFromGallery() async {
    final navigator = Navigator.of(context);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PreviewScreen(
            imagePath: picked.path,
            fromCamera: false,
          ),
        ),
      );
    } on PlatformException {
      _showMessage('Could not open gallery. Please allow photo permission.');
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _capturing) {
      return;
    }
    final navigator = Navigator.of(context);
    setState(() => _capturing = true);
    try {
      final photo = await controller.takePicture();
      if (_flashOn) {
        await controller.setFlashMode(FlashMode.off);
        if (mounted) setState(() => _flashOn = false);
      }
      if (!mounted) return;
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PreviewScreen(
            imagePath: photo.path,
            fromCamera: true,
          ),
        ),
      );
    } on CameraException catch (error) {
      debugPrint('Capture failed: ${error.code} ${error.description}');
      _showMessage('Could not take the photo. Please try again.');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F0C),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0F0C),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppColors.emerald, size: 18),
            SizedBox(width: 8),
            Text(
              'AI Grain Scanner',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          if (controller != null)
            IconButton(
              tooltip: _flashOn ? 'Turn flash off' : 'Turn flash on',
              onPressed: _toggleFlash,
              icon: Icon(
                _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: _flashOn ? Colors.amberAccent : Colors.white,
              ),
            ),
          IconButton(
            tooltip: 'Photo & Dataset Guide',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PhotoGuideScreen()),
            ),
            icon: const Icon(Icons.help_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: _problem != null
            ? _buildProblem(_problem!)
            : controller == null
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.emerald),
                  )
                : _buildCamera(controller),
      ),
    );
  }

  Widget _buildProblem(_CameraProblem problem) {
    switch (problem) {
      case _CameraProblem.permissionDenied:
        return EmptyState(
          foreground: Colors.white,
          icon: Icons.no_photography_outlined,
          title: 'Camera permission needed',
          message:
              'The camera is used only to photograph rice grains. Photos stay '
              'on this phone.',
          actionLabel: 'Allow camera',
          onAction: _retry,
        );
      case _CameraProblem.permissionBlocked:
        return const EmptyState(
          foreground: Colors.white,
          icon: Icons.no_photography_outlined,
          title: 'Camera access is turned off',
          message:
              'Open the app settings, allow Camera, then come back. You can '
              'also use the Gallery button below.',
          actionLabel: 'Open settings',
          onAction: openAppSettings,
        );
      case _CameraProblem.noCamera:
        return const EmptyState(
          foreground: Colors.white,
          icon: Icons.videocam_off_outlined,
          title: 'No camera found',
          message:
              'This device has no usable camera. Go back and use "Gallery" '
              'instead.',
        );
      case _CameraProblem.failed:
        return EmptyState(
          foreground: Colors.white,
          icon: Icons.error_outline,
          title: 'The camera could not start',
          message: 'Close other apps that use the camera, then try again.',
          actionLabel: 'Try again',
          onAction: _retry,
        );
    }
  }

  Widget _buildCamera(CameraController controller) {
    final previewSize = controller.value.previewSize;
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: previewSize?.height ?? 720,
                      height: previewSize?.width ?? 1280,
                      child: CameraPreview(controller),
                    ),
                  ),
                  const _ScannerViewfinder(),
                  const Align(
                    alignment: Alignment.topCenter,
                    child: _TipsBox(),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Modern bottom control dock
        Container(
          padding: const EdgeInsets.fromLTRB(28, 14, 28, 22),
          color: const Color(0xFF0A0F0C),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Gallery shortcut button
              _DockActionButton(
                icon: Icons.photo_library_outlined,
                label: 'Gallery',
                onTap: _pickFromGallery,
              ),

              // Main Shutter Button
              Semantics(
                button: true,
                label: 'Capture photo',
                child: GestureDetector(
                  onTap: _capturing ? null : _capture,
                  child: Container(
                    width: 82,
                    height: 82,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.emerald.withValues(alpha: 0.85),
                        width: 3.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _capturing ? Colors.white54 : Colors.white,
                      ),
                      child: _capturing
                          ? const Padding(
                              padding: EdgeInsets.all(22),
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: AppColors.darkGreen,
                              ),
                            )
                          : const Icon(
                              Icons.camera_alt_rounded,
                              color: AppColors.darkGreen,
                              size: 32,
                            ),
                    ),
                  ),
                ),
              ),

              // Tips / Flash toggle button
              _DockActionButton(
                icon: _flashOn ? Icons.flash_on_rounded : Icons.tips_and_updates_outlined,
                label: _flashOn ? 'Flash On' : 'Tips',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PhotoGuideScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DockActionButton extends StatelessWidget {
  const _DockActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 66,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Square AI viewfinder with emerald corner brackets in the center of the camera preview.
class _ScannerViewfinder extends StatelessWidget {
  const _ScannerViewfinder();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side =
            math.min(constraints.maxWidth, constraints.maxHeight) * 0.78;
        return Center(
          child: IgnorePointer(
            child: SizedBox(
              width: side,
              height: side,
              child: CustomPaint(
                painter: _CornerBracketPainter(),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'AI Focus Zone',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(24),
    );
    canvas.drawRRect(rrect, borderPaint);

    final cornerPaint = Paint()
      ..color = AppColors.emerald
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    const len = 34.0;
    const rad = 24.0;

    // Top-left corner
    final tl = Path()
      ..moveTo(0, len)
      ..lineTo(0, rad)
      ..arcToPoint(const Offset(rad, 0), radius: const Radius.circular(rad))
      ..lineTo(len, 0);
    canvas.drawPath(tl, cornerPaint);

    // Top-right corner
    final tr = Path()
      ..moveTo(size.width - len, 0)
      ..lineTo(size.width - rad, 0)
      ..arcToPoint(
        Offset(size.width, rad),
        radius: const Radius.circular(rad),
      )
      ..lineTo(size.width, len);
    canvas.drawPath(tr, cornerPaint);

    // Bottom-left corner
    final bl = Path()
      ..moveTo(0, size.height - len)
      ..lineTo(0, size.height - rad)
      ..arcToPoint(
        Offset(rad, size.height),
        radius: const Radius.circular(rad),
        clockwise: false,
      )
      ..lineTo(len, size.height);
    canvas.drawPath(bl, cornerPaint);

    // Bottom-right corner
    final br = Path()
      ..moveTo(size.width - len, size.height)
      ..lineTo(size.width - rad, size.height)
      ..arcToPoint(
        Offset(size.width, size.height - rad),
        radius: const Radius.circular(rad),
        clockwise: false,
      )
      ..lineTo(size.width, size.height - len);
    canvas.drawPath(br, cornerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TipsBox extends StatelessWidget {
  const _TipsBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.light_mode_outlined, color: Colors.amberAccent, size: 16),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Place grains on a plain background with good lighting',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
