import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'camera_screen.dart';

/// Best-practices photography guide for users and dataset collectors.
/// Helps users take photos that yield high model classification accuracy.
class PhotoGuideScreen extends StatelessWidget {
  const PhotoGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Photo & Dataset Guide'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header introduction card
            Card(
              color: AppColors.lightGreen.withValues(alpha: 0.5),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_enhance_outlined,
                        color: AppColors.darkGreen,
                        size: 32,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Capturing Quality Samples',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkGreen,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Follow these instructions for accurate AI recognition and reliable dataset collection.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Key Guidelines',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.darkGreen,
              ),
            ),
            const SizedBox(height: 10),

            const _GuideItem(
              step: '1',
              title: 'Plain Background',
              icon: Icons.crop_square_outlined,
              description:
                  'Place grains on a clean, flat white sheet of paper or neutral matte surface. Avoid patterned table cloths or wood grain textures that confuse the classifier.',
              isGood: true,
            ),
            const SizedBox(height: 10),

            const _GuideItem(
              step: '2',
              title: 'Single Layer (No Piling)',
              icon: Icons.grain_outlined,
              description:
                  'Spread grains in a single, even layer (around 20 to 50 grains). Do not stack grains on top of each other so individual shapes remain visible.',
              isGood: true,
            ),
            const SizedBox(height: 10),

            const _GuideItem(
              step: '3',
              title: 'Balanced, Soft Lighting',
              icon: Icons.light_mode_outlined,
              description:
                  'Use bright, diffused natural daylight or two soft light sources. Avoid harsh single-point shadows or flashlight glare directly bouncing off milled rice.',
              isGood: true,
            ),
            const SizedBox(height: 10),

            const _GuideItem(
              step: '4',
              title: 'Parallel Top-Down Angle',
              icon: Icons.stay_current_portrait_outlined,
              description:
                  'Hold your phone directly above the grains (perpendicular, 90° angle), roughly 10–15 cm away. Align grains within the on-screen square guide frame.',
              isGood: true,
            ),
            const SizedBox(height: 10),

            const _GuideItem(
              step: '5',
              title: 'Clean Samples',
              icon: Icons.cleaning_services_outlined,
              description:
                  'Ensure the sample is free from rice hull particles, dust, foreign seeds, or broken stones that could skew the prediction.',
              isGood: true,
            ),
            const SizedBox(height: 20),

            Text(
              'Common Mistakes to Avoid',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.warning,
              ),
            ),
            const SizedBox(height: 10),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: const [
                    _MistakeRow(
                      mistake: 'Blurry or shaky capture',
                      fix: 'Hold phone steady; tap the screen to lock focus before pressing shutter.',
                    ),
                    Divider(color: AppColors.outline, height: 20),
                    _MistakeRow(
                      mistake: 'Strong hand shadows',
                      fix: 'Position light from the side or front instead of directly behind the phone.',
                    ),
                    Divider(color: AppColors.outline, height: 20),
                    _MistakeRow(
                      mistake: 'Mixed rice varieties',
                      fix: 'Scan pure samples only to ensure reliable classification and training data.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const CameraScreen()),
                );
              },
              icon: const Icon(Icons.photo_camera),
              label: const Text('Open Camera to Scan'),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _GuideItem extends StatelessWidget {
  const _GuideItem({
    required this.step,
    required this.title,
    required this.icon,
    required this.description,
    required this.isGood,
  });

  final String step;
  final String title;
  final IconData icon;
  final String description;
  final bool isGood;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: isGood ? AppColors.lightGreen : AppColors.warningBg,
              foregroundColor: isGood ? AppColors.darkGreen : AppColors.warning,
              child: Icon(icon, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$step. $title',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: textTheme.bodySmall?.copyWith(
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({
    required this.mistake,
    required this.fix,
  });

  final String mistake;
  final String fix;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.close, color: AppColors.warning, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                mistake,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                fix,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
