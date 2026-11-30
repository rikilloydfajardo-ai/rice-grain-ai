import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Small rounded label, e.g. "Verified", "Pending", "Low confidence".
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.background,
    this.icon,
  });

  /// Green "Verified" / amber "Pending" badge for nutrition data.
  factory StatusBadge.dataStatus({required bool verified}) {
    return verified
        ? const StatusBadge(
            label: 'FNRI Verified',
            icon: Icons.verified_rounded,
            color: AppColors.darkGreen,
            background: AppColors.lightGreen,
          )
        : const StatusBadge(
            label: 'Pending',
            icon: Icons.hourglass_empty_rounded,
            color: AppColors.warning,
            background: AppColors.warningBg,
          );
  }

  /// Amber badge for scans below the confidence threshold.
  factory StatusBadge.lowConfidence() {
    return const StatusBadge(
      label: 'Low confidence',
      icon: Icons.warning_amber_rounded,
      color: AppColors.warning,
      background: AppColors.warningBg,
    );
  }

  final String label;
  final Color color;
  final Color background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
