import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/variety.dart';

/// Interactive market price estimator based on Cabadbaran City Public Market benchmarks.
class PriceEstimator extends StatefulWidget {
  const PriceEstimator({super.key, required this.variety});

  final Variety variety;

  @override
  State<PriceEstimator> createState() => _PriceEstimatorState();
}

class _PriceEstimatorState extends State<PriceEstimator> {
  double _weightKg = 1.0;

  static const List<double> _quickWeights = [0.5, 1.0, 2.0, 5.0, 25.0, 50.0];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final variety = widget.variety;
    final totalPrice = _weightKg * variety.avgPricePerKg;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.goldLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.storefront_outlined,
                    color: AppColors.warning,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Market Price Estimator',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkGreen,
                        ),
                      ),
                      Text(
                        'Cabadbaran benchmark: ${variety.marketPriceRange}',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Weight selector chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final w in _quickWeights)
                  ChoiceChip(
                    label: Text(
                      w == 25.0
                          ? '25 kg (Sack)'
                          : w == 50.0
                              ? '50 kg (Cavan)'
                              : '${w % 1 == 0 ? w.toInt() : w} kg',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: _weightKg == w,
                    onSelected: (selected) {
                      if (selected) setState(() => _weightKg = w);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Computed Total Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Estimated Cost',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₱${totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkGreen,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_weightKg % 1 == 0 ? _weightKg.toInt() : _weightKg} kg weight',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@ ~₱${variety.avgPricePerKg.toStringAsFixed(0)} / kg',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '*Market retail prices vary by seasonal harvest, milling grade, and vendor.',
              style: textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
