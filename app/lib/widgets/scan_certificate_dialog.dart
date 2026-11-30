import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/nutrition_profile.dart';
import '../models/scan_result.dart';
import '../models/variety.dart';
import 'app_logo.dart';
import 'color_chip.dart';

/// Modal dialog showing a premium CSUCC Capstone AI Grain Scan Certificate.
class ScanCertificateDialog extends StatelessWidget {
  const ScanCertificateDialog({
    super.key,
    required this.result,
    required this.variety,
    required this.profile,
  });

  final ScanResult result;
  final Variety variety;
  final NutritionProfile? profile;

  static void show(
    BuildContext context, {
    required ScanResult result,
    required Variety variety,
    required NutritionProfile? profile,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => ScanCertificateDialog(
        result: result,
        variety: variety,
        profile: profile,
      ),
    );
  }

  void _copyToClipboard(BuildContext context) {
    final buffer = StringBuffer()
      ..writeln('═══════════════════════════════════════')
      ..writeln('       CSUCC RICE GRAIN AI SCAN        ')
      ..writeln('   Caraga State University Cabadbaran  ')
      ..writeln('═══════════════════════════════════════')
      ..writeln('Variety: ${variety.name}')
      ..writeln('Grain Color: ${variety.grainColor}')
      ..writeln('AI Confidence: ${formatPercent(result.top.confidence)}')
      ..writeln('Scan Date: ${formatDateTime(result.createdAt)}')
      ..writeln(
        'Status: ${result.isConfident ? "Confident Classification" : "Low Confidence"}',
      )
      ..writeln('Water-to-Grain Ratio: 1:${variety.waterRatio}')
      ..writeln('Cooking Time: ~${variety.cookingTimeMins} mins')
      ..writeln('Market Price: ${variety.marketPriceRange}');

    if (profile != null && profile!.hasValues) {
      final nutrients = {for (final n in profile!.nutrients) n.key: n};
      buffer
        ..writeln('───────────────────────────────────────')
        ..writeln('DOST-FNRI PhilFCT Nutrition (per 100g):')
        ..writeln('• Energy: ${nutrients["energy"]?.amount ?? "—"} kcal')
        ..writeln('• Protein: ${nutrients["protein"]?.amount ?? "—"} g')
        ..writeln('• Carbohydrate: ${nutrients["carbohydrate"]?.amount ?? "—"} g')
        ..writeln('• Dietary Fiber: ${nutrients["dietary_fiber"]?.amount ?? "—"} g');
    }

    buffer.writeln('═══════════════════════════════════════');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Scan certificate copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nutrients = profile != null
        ? {for (final n in profile!.nutrients) n.key: n}
        : null;

    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Obsidian-Gold Certificate Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: const BoxDecoration(
                gradient: AppGradients.obsidianHero,
              ),
              child: Row(
                children: [
                  const AppLogo(size: 46),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OFFICIAL SCAN CERTIFICATE',
                          style: TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.7,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'CSUCC BSIT AI Research System',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    result.isConfident
                        ? Icons.verified_rounded
                        : Icons.warning_amber_rounded,
                    color: result.isConfident
                        ? AppColors.mintGlow
                        : AppColors.gold,
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    variety.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.obsidian,
                      letterSpacing: -0.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  ColorChip(
                    colorHex: variety.colorHex,
                    label: variety.grainColor,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: result.isConfident
                          ? AppColors.lightGreen
                          : AppColors.warningBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'AI Match: ${formatPercent(result.top.confidence)} (${result.isConfident ? "Verified High" : "Low Confidence"})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: result.isConfident
                            ? AppColors.darkGreen
                            : AppColors.warning,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Column(
                      children: [
                        _SpecRow(
                          label: 'Timestamp',
                          value: formatDateTime(result.createdAt),
                        ),
                        const Divider(color: AppColors.outline, height: 14),
                        _SpecRow(
                          label: 'Water Ratio',
                          value: '1 : ${variety.waterRatio}',
                        ),
                        const Divider(color: AppColors.outline, height: 14),
                        _SpecRow(
                          label: 'Cooking Time',
                          value: '~${variety.cookingTimeMins} mins',
                        ),
                        const Divider(color: AppColors.outline, height: 14),
                        _SpecRow(
                          label: 'Market Price',
                          value: variety.marketPriceRange,
                        ),
                        if (nutrients != null) ...[
                          const Divider(color: AppColors.outline, height: 14),
                          _SpecRow(
                            label: 'Energy (per 100g)',
                            value: '${nutrients["energy"]?.amount ?? "—"} kcal',
                          ),
                          const Divider(color: AppColors.outline, height: 14),
                          _SpecRow(
                            label: 'Protein (per 100g)',
                            value: '${nutrients["protein"]?.amount ?? "—"} g',
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Close'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.obsidian,
                          ),
                          onPressed: () => _copyToClipboard(context),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Copy Card'),
                        ),
                      ),
                    ],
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

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: AppColors.obsidian,
          ),
        ),
      ],
    );
  }
}
