import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Small notice shown whenever results come from the mock classifier, so
/// nobody mistakes simulated output for a real prediction.
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          Icon(Icons.science_outlined, size: 18, color: AppColors.warning),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Demo mode — no trained model yet. Results are simulated.',
              style: TextStyle(fontSize: 12.5, color: AppColors.warning),
            ),
          ),
        ],
      ),
    );
  }
}
