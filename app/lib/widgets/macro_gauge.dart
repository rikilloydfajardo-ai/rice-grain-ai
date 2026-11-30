import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/nutrition_profile.dart';
import '../models/variety.dart';

/// Animated visual macronutrient proportion bar (Carbs, Protein, Fiber, Fat)
/// with dietary & health tags.
class MacroGauge extends StatelessWidget {
  const MacroGauge({
    super.key,
    required this.variety,
    required this.profile,
    this.servingGrams = 100.0,
  });

  final Variety variety;
  final NutritionProfile? profile;
  final double servingGrams;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (profile == null || !profile!.hasValues) {
      return const SizedBox.shrink();
    }

    final nutrients = {for (final n in profile!.nutrients) n.key: n};
    final energy = nutrients['energy']?.amountFor(servingGrams) ?? 0.0;
    final carbs = nutrients['carbohydrate']?.amountFor(servingGrams) ?? 0.0;
    final protein = nutrients['protein']?.amountFor(servingGrams) ?? 0.0;
    final fiber = nutrients['dietary_fiber']?.amountFor(servingGrams) ?? 0.0;
    final fat = nutrients['total_fat']?.amountFor(servingGrams) ?? 0.0;

    final totalMacros = carbs + protein + fiber + fat;
    final safeTotal = totalMacros > 0 ? totalMacros : 1.0;

    final carbsPct = (carbs / safeTotal) * 100;
    final proteinPct = (protein / safeTotal) * 100;
    final fiberPct = (fiber / safeTotal) * 100;
    final fatPct = (fat / safeTotal) * 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.pie_chart_outline_rounded,
                  color: AppColors.green,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Macro Proportions (${formatAmount(servingGrams)}g)',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                  ),
                ),
                if (energy > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.goldLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      '${formatAmount(energy)} kcal',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Segmented Proportion Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 14,
                child: Row(
                  children: [
                    if (carbs > 0)
                      Expanded(
                        flex: (carbs * 10).toInt().clamp(1, 1000),
                        child: Container(color: AppColors.darkGreen),
                      ),
                    if (protein > 0)
                      Expanded(
                        flex: (protein * 10).toInt().clamp(1, 1000),
                        child: Container(color: AppColors.green),
                      ),
                    if (fiber > 0)
                      Expanded(
                        flex: (fiber * 10).toInt().clamp(1, 1000),
                        child: Container(color: AppColors.gold),
                      ),
                    if (fat > 0)
                      Expanded(
                        flex: (fat * 10).toInt().clamp(1, 1000),
                        child: Container(color: const Color(0xFFD97706)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Legend Row
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _LegendDot(
                  label: 'Carbs: ${formatAmount(carbs)}g (${carbsPct.toStringAsFixed(0)}%)',
                  color: AppColors.darkGreen,
                ),
                _LegendDot(
                  label: 'Protein: ${formatAmount(protein)}g (${proteinPct.toStringAsFixed(0)}%)',
                  color: AppColors.green,
                ),
                if (fiber > 0)
                  _LegendDot(
                    label: 'Fiber: ${formatAmount(fiber)}g (${fiberPct.toStringAsFixed(0)}%)',
                    color: AppColors.gold,
                  ),
                if (fat > 0)
                  _LegendDot(
                    label: 'Fat: ${formatAmount(fat)}g (${fatPct.toStringAsFixed(0)}%)',
                    color: const Color(0xFFD97706),
                  ),
              ],
            ),

            // Dietary & Health Badges
            if (variety.healthTags.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Divider(color: AppColors.outline),
              const SizedBox(height: 8),
              Text(
                'Dietary & Health Profile',
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in variety.healthTags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: AppColors.green.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: AppColors.darkGreen,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            tag,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.darkGreen,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
