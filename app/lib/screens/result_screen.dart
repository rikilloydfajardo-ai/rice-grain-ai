import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/scan_result.dart';
import '../providers/app_data_provider.dart';
import '../widgets/color_chip.dart';
import '../widgets/confidence_bar.dart';
import '../widgets/cooking_calculator.dart';
import '../widgets/demo_banner.dart';
import '../widgets/macro_gauge.dart';
import '../widgets/price_calculator.dart';
import '../widgets/scan_certificate_dialog.dart';
import '../widgets/status_badge.dart';
import 'compare_screen.dart';
import 'kitchen_hub_screen.dart';
import 'nutrition_screen.dart';

/// Shows what the classifier decided: modern hero photo header, circular confidence
/// gauge, top-3 ranked predictions, nutrition & cooking calculators.
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.result,
    this.fromHistory = false,
  });

  final ScanResult result;

  /// true when opened from the History screen (no "Retake" button then).
  final bool fromHistory;

  void _copySummary(BuildContext context, String varietyName, double confidence) {
    final text = 'Rice Grain AI Scan:\n'
        'Variety: $varietyName\n'
        'Confidence: ${formatPercent(confidence)}\n'
        'Status: ${result.isConfident ? "Confident" : "Low confidence"}\n'
        'Timestamp: ${formatDateTime(result.createdAt)}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Scan summary copied to clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appData = context.watch<AppDataProvider>();
    final textTheme = Theme.of(context).textTheme;
    final top = result.top;
    final variety = appData.varietyById(top.label);
    final profile = appData.profileFor(variety);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis Result'),
        actions: [
          IconButton(
            tooltip: 'View Scan Certificate',
            icon: const Icon(Icons.verified_outlined),
            onPressed: () => ScanCertificateDialog.show(
              context,
              result: result,
              variety: variety,
              profile: profile,
            ),
          ),
          IconButton(
            tooltip: 'Copy Scan Details',
            icon: const Icon(Icons.copy_outlined),
            onPressed: () => _copySummary(context, variety.name, top.confidence),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            if (result.isDemo) ...[
              const DemoBanner(),
              const SizedBox(height: 12),
            ],

            // 1. Analyzed Photo Hero Card with overlaid Status & Timestamp Pills
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: AppShadows.soft,
                border: Border.all(color: AppColors.outline),
              ),
              clipBehavior: Clip.antiAlias,
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(
                      File(result.imagePath),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => const ColoredBox(
                        color: AppColors.outline,
                        child: Center(
                          child: Icon(Icons.image_not_supported_outlined),
                        ),
                      ),
                    ),
                    // Subtle gradient scrim at bottom for readable badges
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.25),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.65),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: result.isConfident
                              ? AppColors.darkGreen.withValues(alpha: 0.9)
                              : AppColors.warning.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              result.isConfident
                                  ? Icons.verified_rounded
                                  : Icons.warning_amber_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              result.isConfident
                                  ? 'HIGH CONFIDENCE MATCH'
                                  : 'LOW CONFIDENCE',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 12,
                      left: 14,
                      right: 14,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            color: Colors.white70,
                            size: 14,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            formatDateTime(result.createdAt),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              variety.marketPriceRange,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 2. Low-confidence warning box (when below threshold)
            if (!result.isConfident) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warningBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Low confidence — please retake the photo',
                            style: textTheme.titleSmall?.copyWith(
                              color: AppColors.warning,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'The best guess is below '
                            '${formatPercent(AppConfig.confidenceThreshold)}, '
                            'so it is not treated as a reliable result. Use a '
                            'plain background, better lighting, and fill the '
                            'frame.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 3. Top Identified Variety Card with Circular Confidence Gauge
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                result.isConfident
                                    ? 'IDENTIFIED VARIETY'
                                    : 'BEST ESTIMATE',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                  color: AppColors.green,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                variety.name,
                                style: textTheme.headlineSmall?.copyWith(
                                  color: AppColors.darkGreen,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  ColorChip(
                                    colorHex: variety.colorHex,
                                    label: 'Grain color: ${variety.grainColor}',
                                  ),
                                  if (!result.isConfident)
                                    StatusBadge.lowConfidence(),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        _CircularConfidenceGauge(
                          confidence: top.confidence,
                          isConfident: result.isConfident,
                        ),
                      ],
                    ),
                    if (variety.description.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          variety.description,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    // Quick Action Strip inside the hero result card
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(44),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onPressed: () => _openNutrition(context),
                            icon: const Icon(Icons.restaurant_menu_rounded, size: 17),
                            label: const Text(
                              'Nutrition',
                              style: TextStyle(fontSize: 13.5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(44),
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => KitchenHubScreen(
                                  initialVarietyId: variety.id,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.timer_outlined, size: 17),
                            label: const Text(
                              'Cook Timer',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CompareScreen(
                              initialVarietyIdA: variety.id,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.compare_arrows_rounded, size: 17),
                        label: const Text(
                          'Compare with Another Variety',
                          style: TextStyle(fontSize: 13.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 4. Top-3 Predictions Breakdown Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.analytics_outlined,
                          color: AppColors.darkGreen,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Top ${result.predictions.length} AI Predictions',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.darkGreen,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < result.predictions.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      ConfidenceBar(
                        rank: i + 1,
                        label:
                            appData.varietyById(result.predictions[i].label).name,
                        confidence: result.predictions[i].confidence,
                        highlighted: i == 0,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 5. Macro Gauge & Health Profile
            if (profile != null && profile.hasValues) ...[
              MacroGauge(variety: variety, profile: profile),
              const SizedBox(height: 14),
            ],

            // 6. Rice-to-Water Cooking Guide
            CookingCalculator(variety: variety),
            const SizedBox(height: 14),

            // 7. Cabadbaran Market Price Estimator
            PriceEstimator(variety: variety),
            const SizedBox(height: 18),

            // 8. Bottom Action Buttons
            FilledButton.tonalIcon(
              onPressed: () => ScanCertificateDialog.show(
                context,
                result: result,
                variety: variety,
                profile: profile,
              ),
              icon: const Icon(Icons.verified_outlined),
              label: const Text('View Official Scan Certificate'),
            ),
            const SizedBox(height: 10),

            if (!result.isConfident && !fromHistory) ...[
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retake Photo'),
              ),
              const SizedBox(height: 10),
            ],
            if (result.isConfident)
              FilledButton.icon(
                onPressed: () => _openNutrition(context),
                icon: const Icon(Icons.restaurant_menu_rounded),
                label: const Text('View Full Nutritional Info'),
              )
            else
              OutlinedButton.icon(
                onPressed: () => _openNutrition(context),
                icon: const Icon(Icons.restaurant_menu_rounded),
                label: const Text('View Full Nutritional Info'),
              ),

            if (!fromHistory) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                icon: const Icon(Icons.home_outlined, size: 18),
                label: const Text('Back to Home Dashboard'),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'This is an AI estimate, not a laboratory result.',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openNutrition(BuildContext context) {
    final variety =
        context.read<AppDataProvider>().varietyById(result.top.label);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NutritionScreen(variety: variety),
      ),
    );
  }
}

class _CircularConfidenceGauge extends StatelessWidget {
  const _CircularConfidenceGauge({
    required this.confidence,
    required this.isConfident,
  });

  final double confidence;
  final bool isConfident;

  @override
  Widget build(BuildContext context) {
    final color = isConfident ? AppColors.green : AppColors.warning;
    final bgColor = isConfident ? AppColors.lightGreen : AppColors.warningBg;

    return Container(
      width: 78,
      height: 78,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: confidence.clamp(0.0, 1.0),
            strokeWidth: 6.5,
            backgroundColor: Colors.white,
            color: color,
            strokeCap: StrokeCap.round,
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatPercent(confidence),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: isConfident ? AppColors.darkGreen : AppColors.warning,
                  ),
                ),
                Text(
                  'Match',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
