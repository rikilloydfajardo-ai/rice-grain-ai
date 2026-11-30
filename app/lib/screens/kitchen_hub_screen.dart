import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/variety.dart';
import '../providers/app_data_provider.dart';

/// Smart Rice Kitchen Hub: combines interactive multi-cup water ratio planner,
/// Cabadbaran market budget estimator, and a live countdown cooking timer.
class KitchenHubScreen extends StatefulWidget {
  const KitchenHubScreen({super.key, this.initialVarietyId});

  final String? initialVarietyId;

  @override
  State<KitchenHubScreen> createState() => _KitchenHubScreenState();
}

class _KitchenHubScreenState extends State<KitchenHubScreen> {
  String _selectedVarietyId = '';
  int _cups = 2;

  Timer? _timer;
  int _totalSeconds = 25 * 60;
  int _remainingSeconds = 25 * 60;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    final varieties = context.read<AppDataProvider>().varieties;
    if (varieties.isNotEmpty) {
      final initial = widget.initialVarietyId != null
          ? varieties.firstWhere(
              (v) => v.id == widget.initialVarietyId,
              orElse: () => varieties.first,
            )
          : varieties.first;
      _selectedVarietyId = initial.id;
      _resetTimerFor(initial);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetTimerFor(Variety variety) {
    _timer?.cancel();
    _running = false;
    _totalSeconds = variety.cookingTimeMins * 60;
    _remainingSeconds = _totalSeconds;
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      setState(() => _remainingSeconds = _totalSeconds);
    }

    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cooking timer complete! Let the rice steam & fluff.'),
          ),
        );
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  String _formatClock(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final appData = context.watch<AppDataProvider>();
    final varieties = appData.varieties;

    if (varieties.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Smart Kitchen Hub')),
        body: const Center(child: Text('No varieties loaded.')),
      );
    }

    final variety = appData.varietyById(
      _selectedVarietyId.isEmpty ? varieties.first.id : _selectedVarietyId,
    );

    // Calculations: 1 rice cup ≈ 180 g raw grain, 1 cup water ≈ 240 mL
    final rawGrams = _cups * 180;
    final waterCups = _cups * variety.waterRatio;
    final waterMl = (waterCups * 240).round();
    final estCost = (rawGrams / 1000.0) * variety.avgPricePerKg;
    final estServings = (_cups * 2.2).round();
    final progress = _totalSeconds > 0
        ? (_totalSeconds - _remainingSeconds) / _totalSeconds
        : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Kitchen Hub'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
          children: [
            // 1. Variety Picker Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'CHOOSE GRAIN VARIETY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: variety.id,
                      isExpanded: true,
                      items: [
                        for (final v in varieties)
                          DropdownMenuItem(
                            value: v.id,
                            child: Row(
                              children: [
                                Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: colorFromHex(v.colorHex),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.black26),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    v.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (id) {
                        if (id == null) return;
                        final next = appData.varietyById(id);
                        setState(() {
                          _selectedVarietyId = id;
                          _resetTimerFor(next);
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Raw Grain Cups',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: AppColors.obsidian,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lightGreen,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$_cups ${_cups == 1 ? "cup" : "cups"} (~$rawGrams g)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: AppColors.darkGreen,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: _cups.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      activeColor: AppColors.green,
                      label: '$_cups cups',
                      onChanged: (val) => setState(() => _cups = val.round()),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // 2. Calculated Kitchen Specs Grid
            Row(
              children: [
                Expanded(
                  child: _KitchenMetricCard(
                    icon: Icons.water_drop_rounded,
                    color: const Color(0xFF0284C7),
                    bg: const Color(0xFFE0F2FE),
                    title: 'Water Needed',
                    value: '${waterCups.toStringAsFixed(2)} cups',
                    sub: '$waterMl mL (1:${variety.waterRatio})',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _KitchenMetricCard(
                    icon: Icons.payments_rounded,
                    color: AppColors.warning,
                    bg: AppColors.goldLight,
                    title: 'Est. Cost',
                    value: '₱${estCost.toStringAsFixed(2)}',
                    sub: '~$estServings servings',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // 3. Interactive Live Cooking Countdown Timer
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: AppGradients.obsidianHero,
                boxShadow: AppShadows.elevated,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.timer_rounded,
                        color: AppColors.mintGlow,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Live Cooking Timer • ${variety.name}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14.5,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 164,
                    height: 164,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          strokeWidth: 10,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          color: _running ? AppColors.mintGlow : AppColors.gold,
                          strokeCap: StrokeCap.round,
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatClock(_remainingSeconds),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              Text(
                                _running
                                    ? 'COOKING...'
                                    : '${variety.cookingTimeMins} MIN PRESET',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.7),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                _running ? AppColors.gold : AppColors.emerald,
                            foregroundColor: AppColors.obsidian,
                          ),
                          onPressed: _toggleTimer,
                          icon: Icon(
                            _running
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(_running ? 'Pause Timer' : 'Start Timer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton.filledTonal(
                        tooltip: 'Reset Timer',
                        style: IconButton.styleFrom(
                          minimumSize: const Size(54, 54),
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => setState(() => _resetTimerFor(variety)),
                        icon: const Icon(Icons.replay_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 4. Chef / Preparation Tips Card
            if (variety.cookingTips.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.lightGreen,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.restaurant_rounded,
                          color: AppColors.darkGreen,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Recommended Preparation Tips',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppColors.obsidian,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              variety.cookingTips,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _KitchenMetricCard extends StatelessWidget {
  const _KitchenMetricCard({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.value,
    required this.sub,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppColors.obsidian,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sub,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
