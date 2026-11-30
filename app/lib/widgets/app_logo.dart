import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Official Rice Grain AI App Logo featuring the new faceted golden rice grain
/// inside a luminous AI scan ring over an obsidian-jade emblem.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 96, this.showGoldRing = true});

  final double size;
  final bool showGoldRing;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size * 0.26);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: showGoldRing
            ? Border.all(
                color: AppColors.gold.withValues(alpha: 0.55),
                width: size >= 80 ? 2.2 : 1.4,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: AppColors.obsidian.withValues(alpha: 0.32),
            blurRadius: size * 0.22,
            offset: Offset(0, size * 0.08),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Image.asset(
          'assets/images/app_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            decoration: const BoxDecoration(
              gradient: AppGradients.obsidianHero,
            ),
            child: Center(
              child: Icon(
                Icons.grain_rounded,
                size: size * 0.52,
                color: AppColors.goldLight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
