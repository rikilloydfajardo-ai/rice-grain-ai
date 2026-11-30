import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/scan_result.dart';
import '../providers/app_data_provider.dart';
import '../providers/history_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import 'result_screen.dart';

/// Past scans, newest first, with a summary insights banner and modern scan cards.
class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, this.showBackButton = true});

  final bool showBackButton;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              confirmLabel,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  Future<void> _deleteOne(BuildContext context, ScanResult scan) async {
    final history = context.read<HistoryProvider>();
    final ok = await _confirm(
      context,
      title: 'Delete this scan?',
      message: 'The photo and its result will be removed from this phone.',
      confirmLabel: 'Delete',
    );
    if (ok) await history.delete(scan);
  }

  Future<void> _clearAll(BuildContext context) async {
    final history = context.read<HistoryProvider>();
    final count = history.scans.length;
    final ok = await _confirm(
      context,
      title: 'Clear all history?',
      message: 'All $count scans and their photos will be removed from this '
          'phone. This cannot be undone.',
      confirmLabel: 'Clear all',
    );
    if (ok) await history.clearAll();
  }

  @override
  Widget build(BuildContext context) {
    final scans = context.watch<HistoryProvider>().scans;
    final confidentCount = scans.where((s) => s.isConfident).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
        automaticallyImplyLeading: showBackButton,
        actions: [
          if (scans.isNotEmpty)
            IconButton(
              tooltip: 'Clear all',
              onPressed: () => _clearAll(context),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: scans.isEmpty
            ? const EmptyState(
                icon: Icons.history_rounded,
                title: 'No scans yet',
                message:
                    'Tap the camera button below to scan rice grains and build your history.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
                children: [
                  // Summary overview pill banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _HistoryMetric(
                          label: 'Total Scans',
                          value: '${scans.length}',
                          color: AppColors.darkGreen,
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.outline,
                        ),
                        _HistoryMetric(
                          label: 'High Confidence',
                          value: '$confidentCount',
                          color: AppColors.green,
                        ),
                        Container(
                          width: 1,
                          height: 28,
                          color: AppColors.outline,
                        ),
                        _HistoryMetric(
                          label: 'Low Confidence',
                          value: '${scans.length - confidentCount}',
                          color: AppColors.warning,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (var i = 0; i < scans.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _HistoryTile(
                      scan: scans[i],
                      onDelete: () => _deleteOne(context, scans[i]),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _HistoryMetric extends StatelessWidget {
  const _HistoryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.scan, required this.onDelete});

  final ScanResult scan;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final variety =
        context.watch<AppDataProvider>().varietyById(scan.top.label);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultScreen(result: scan, fromHistory: true),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
          child: Row(
            children: [
              // Thumbnail with grain color badge overlay
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(scan.imagePath),
                  width: 66,
                  height: 66,
                  cacheWidth: 192,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stack) => Container(
                    width: 66,
                    height: 66,
                    color: AppColors.outline,
                    child: const Icon(Icons.image_not_supported_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: colorFromHex(variety.colorHex),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black26),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            variety.name,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.darkGreen,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scan.isConfident
                                ? AppColors.lightGreen
                                : AppColors.warningBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${formatPercent(scan.top.confidence)} Match',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: scan.isConfident
                                  ? AppColors.darkGreen
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                        if (scan.isDemo) ...[
                          const SizedBox(width: 6),
                          const StatusBadge(
                            label: 'Demo',
                            color: AppColors.warning,
                            background: AppColors.warningBg,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatDateTime(scan.createdAt),
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
