import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';

/// One row of the top-3 list: rank badge, name, percentage, and a rounded bar.
class ConfidenceBar extends StatelessWidget {
  const ConfidenceBar({
    super.key,
    required this.label,
    required this.confidence,
    this.highlighted = false,
    this.rank,
  });

  final String label;

  /// 0.0 to 1.0.
  final double confidence;

  /// true for the top prediction (drawn in a stronger color).
  final bool highlighted;

  /// Optional 1-based rank (#1, #2, #3).
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final barColor = highlighted ? AppColors.green : AppColors.gold;
    final badgeBg = highlighted ? AppColors.lightGreen : AppColors.cream;
    final badgeFg = highlighted ? AppColors.darkGreen : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.softGreen : AppColors.cream.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted
              ? AppColors.green.withValues(alpha: 0.3)
              : AppColors.outline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (rank != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$rank',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: highlighted ? FontWeight.w800 : FontWeight.w600,
                    color: highlighted ? AppColors.darkGreen : AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: highlighted ? AppColors.darkGreen : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: highlighted ? null : Border.all(color: AppColors.outline),
                ),
                child: Text(
                  formatPercent(confidence),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: highlighted ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: confidence.clamp(0.0, 1.0),
              minHeight: 9,
              backgroundColor: Colors.white,
              color: barColor,
            ),
          ),
        ],
      ),
    );
  }
}
