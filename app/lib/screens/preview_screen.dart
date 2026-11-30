import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:provider/provider.dart';

import '../core/errors.dart';
import '../core/theme.dart';
import '../providers/classifier_provider.dart';
import '../providers/history_provider.dart';
import '../widgets/demo_banner.dart';
import 'result_screen.dart';

/// Shows the captured/picked photo. The user can crop it, retake it, or send
/// it to the TFLite classifier with "Analyze Rice Grains".
class PreviewScreen extends StatefulWidget {
  const PreviewScreen({
    super.key,
    required this.imagePath,
    required this.fromCamera,
  });

  final String imagePath;

  /// true = came from the camera screen, false = picked from the gallery.
  final bool fromCamera;

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  late String _imagePath = widget.imagePath;
  bool _analyzing = false;
  bool _imageBroken = false;

  Future<void> _crop() async {
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: _imagePath,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Rice Sample',
            toolbarColor: AppColors.darkGreen,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColors.green,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
        ],
      );
      if (cropped == null || !mounted) return;
      setState(() {
        _imagePath = cropped.path;
        _imageBroken = false;
      });
    } catch (error) {
      debugPrint('Crop failed: $error');
      _showError('This photo could not be cropped.');
    }
  }

  Future<void> _analyze() async {
    final classifier = context.read<ClassifierProvider>();
    final history = context.read<HistoryProvider>();
    final navigator = Navigator.of(context);

    setState(() => _analyzing = true);
    try {
      final image = File(_imagePath);
      final predictions = await classifier.classify(image);
      if (predictions.isEmpty) {
        throw const ClassifierException('The classifier returned no result.');
      }
      final result = await history.saveScan(
        image: image,
        predictions: predictions,
        isDemo: classifier.isDemoMode,
      );
      if (!mounted) return;
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => ResultScreen(result: result)),
      );
    } catch (error) {
      debugPrint('Analyze failed: $error');
      if (!mounted) return;
      setState(() => _analyzing = false);
      _showError(friendlyError(error));
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Could not continue'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.watch<ClassifierProvider>().isDemoMode;
    final retakeLabel = widget.fromCamera ? 'Retake' : 'Change Photo';

    return PopScope(
      canPop: !_analyzing,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Review Sample'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                child: Column(
                  children: [
                    if (isDemo) ...[
                      const DemoBanner(),
                      const SizedBox(height: 12),
                    ],
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppShadows.soft,
                          border: Border.all(color: AppColors.outline, width: 1.5),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(
                              color: const Color(0xFF111827),
                              child: Image.file(
                                File(_imagePath),
                                key: ValueKey(_imagePath),
                                fit: BoxFit.contain,
                                errorBuilder: (context, error, stack) {
                                  WidgetsBinding.instance
                                      .addPostFrameCallback((_) {
                                    if (mounted && !_imageBroken) {
                                      setState(() => _imageBroken = true);
                                    }
                                  });
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Text(
                                        'This image could not be opened. It may be '
                                        'damaged or in an unsupported format.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.white),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            Positioned(
                              top: 12,
                              left: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.crop_free_rounded,
                                      size: 14,
                                      color: AppColors.emerald,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      '224×224 Center-Crop Ready',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _analyzing
                                ? null
                                : () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            label: Text(retakeLabel),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                _analyzing || _imageBroken ? null : _crop,
                            icon: const Icon(Icons.crop_rounded, size: 20),
                            label: const Text('Crop Square'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.darkGreen,
                        minimumSize: const Size.fromHeight(56),
                      ),
                      onPressed: _analyzing || _imageBroken ? null : _analyze,
                      icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                      label: const Text(
                        'Analyze Rice Grains',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_analyzing)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: 0.65),
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: AppShadows.elevated,
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: CircularProgressIndicator(
                                strokeWidth: 3.5,
                                color: AppColors.green,
                              ),
                            ),
                            SizedBox(height: 18),
                            Text(
                              'Analyzing Rice Grains…',
                              style: TextStyle(
                                color: AppColors.darkGreen,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Running on-device TFLite model & matching DOST-FNRI nutritional profile',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
