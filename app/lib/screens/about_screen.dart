import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../providers/app_data_provider.dart';
import '../providers/classifier_provider.dart';
import '../widgets/app_logo.dart';

/// Modernized Project Information, AI Neural Engine Diagnostics, Data Sources & Maintenance.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  bool _reloading = false;

  Future<void> _reloadNutrition() async {
    final appData = context.read<AppDataProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _reloading = true);
    try {
      final count = await appData.reseedNutrition();
      messenger.showSnackBar(
        SnackBar(content: Text('Nutrition data reloaded ($count profiles).')),
      );
    } catch (error) {
      debugPrint('Reseed failed: $error');
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not reload nutrition data. Check nutrition.json for errors.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _reloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final classifier = context.watch<ClassifierProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.obsidian,
        foregroundColor: Colors.white,
        title: const Text(
          'About Capstone Project',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Obsidian-Jade Project Hero Banner
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
            decoration: const BoxDecoration(
              gradient: AppGradients.obsidianHero,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              children: [
                const AppLogo(size: 84),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.gold.withValues(alpha: 0.45),
                    ),
                  ),
                  child: const Text(
                    'CSUCC • BSIT CAPSTONE PROJECT',
                    style: TextStyle(
                      color: AppColors.goldLight,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  AppInfo.projectTitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${AppInfo.institution} · ${AppInfo.location}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
            child: Column(
              children: [
                _Section(
                  icon: Icons.memory_rounded,
                  title: 'AI Neural Engine Status',
                  children: [
                    Row(
                      children: [
                        Icon(
                          classifier.isDemoMode
                              ? Icons.science_outlined
                              : Icons.verified_rounded,
                          size: 18,
                          color: classifier.isDemoMode
                              ? AppColors.warning
                              : AppColors.green,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            classifier.isDemoMode
                                ? 'Demo mode (mock classifier)'
                                : 'MobileNetV2 TFLite Model Active',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.obsidian,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(classifier.description, style: textTheme.bodySmall),
                    if (classifier.fallbackReason != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Reason: ${classifier.fallbackReason}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Confidence threshold: '
                      '${formatPercent(AppConfig.confidenceThreshold)} · 100% '
                      'offline on-device execution',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                _Section(
                  icon: Icons.groups_rounded,
                  title: 'Research Team',
                  children: [
                    for (final member in AppInfo.teamMembers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $member'),
                      ),
                    const SizedBox(height: 6),
                    const Text(
                      'Adviser: ${AppInfo.adviser}',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                _Section(
                  icon: Icons.menu_book_rounded,
                  title: 'Verified Data Sources',
                  children: [
                    for (final source in AppInfo.dataSources)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text('• $source', style: textTheme.bodySmall),
                      ),
                  ],
                ),
                const _Section(
                  icon: Icons.shield_outlined,
                  title: 'Disclaimer',
                  children: [
                    Text(
                      AppInfo.disclaimer,
                      style: TextStyle(fontSize: 12.5, height: 1.4),
                    ),
                  ],
                ),
                _Section(
                  icon: Icons.storage_rounded,
                  title: 'SQLite Database Maintenance',
                  children: [
                    const Text(
                      'DOST-FNRI PhilFCT tables are cached locally in SQLite. Tap below to re-seed from bundled JSON.',
                      style: TextStyle(fontSize: 12.5),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reloading ? null : _reloadNutrition,
                      icon: _reloading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: const Text('Reload Nutrition Database'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });

  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 17, color: AppColors.green),
                  const SizedBox(width: 7),
                  Text(
                    title.toUpperCase(),
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.green,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.7,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
