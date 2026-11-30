import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/nutrition_profile.dart';
import '../models/variety.dart';
import '../providers/app_data_provider.dart';
import '../widgets/color_chip.dart';
import '../widgets/status_badge.dart';

/// Side-by-side comparison tool for two rice varieties.
/// Compares physical characteristics, category, and nutritional profile.
class CompareScreen extends StatefulWidget {
  const CompareScreen({
    super.key,
    this.initialVarietyIdA,
    this.initialVarietyIdB,
    this.showBackButton = true,
  });

  final String? initialVarietyIdA;
  final String? initialVarietyIdB;
  final bool showBackButton;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late String _selectedIdA;
  late String _selectedIdB;

  @override
  void initState() {
    super.initState();
    final appData = context.read<AppDataProvider>();
    final varieties = appData.varieties;

    if (varieties.isNotEmpty) {
      _selectedIdA = widget.initialVarietyIdA ?? varieties.first.id;
      if (varieties.length > 1) {
        _selectedIdB = widget.initialVarietyIdB ??
            (varieties.first.id == _selectedIdA
                ? varieties[1].id
                : varieties.first.id);
      } else {
        _selectedIdB = _selectedIdA;
      }
    } else {
      _selectedIdA = '';
      _selectedIdB = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final appData = context.watch<AppDataProvider>();
    final varieties = appData.varieties;

    if (varieties.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Compare Varieties'),
          automaticallyImplyLeading: widget.showBackButton,
        ),
        body: const Center(child: Text('No rice varieties loaded.')),
      );
    }

    final varietyA = appData.varietyById(_selectedIdA);
    final varietyB = appData.varietyById(_selectedIdB);

    final profileA = appData.profileFor(varietyA);
    final profileB = appData.profileFor(varietyB);

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare Varieties'),
        automaticallyImplyLeading: widget.showBackButton,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Selectors row
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select varieties to compare',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedIdA,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Variety A',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: [
                              for (final v in varieties)
                                DropdownMenuItem(
                                  value: v.id,
                                  child: Text(
                                    v.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedIdA = val);
                            },
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 4),
                          child: null,
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Swap Varieties',
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.goldLight,
                            foregroundColor: AppColors.warning,
                          ),
                          onPressed: () {
                            setState(() {
                              final tmp = _selectedIdA;
                              _selectedIdA = _selectedIdB;
                              _selectedIdB = tmp;
                            });
                          },
                          icon: const Icon(Icons.swap_horiz_rounded, size: 20),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedIdB,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Variety B',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: [
                              for (final v in varieties)
                                DropdownMenuItem(
                                  value: v.id,
                                  child: Text(
                                    v.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _selectedIdB = val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Overview header cards
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _VarietyOverviewCard(
                    variety: varietyA,
                    profile: profileA,
                    tag: 'A',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _VarietyOverviewCard(
                    variety: varietyB,
                    profile: profileB,
                    tag: 'B',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Nutritional Side-by-side Table
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.table_chart_outlined,
                          color: AppColors.darkGreen,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Nutrition per 100 g (Raw)',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildComparisonTable(profileA, profileB, textTheme),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Data sources caveat
            Card(
              color: AppColors.cream,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: AppColors.warning,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Nutrition values derived from DOST-FNRI PhilFCT reference data. If values show "—", verification for that specific variety is currently pending.',
                        style: TextStyle(fontSize: 12),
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

  Widget _buildComparisonTable(
    NutritionProfile? profileA,
    NutritionProfile? profileB,
    TextTheme textTheme,
  ) {
    // Collect all nutrient keys present in either profile
    final keys = <String>{};
    final Map<String, NutrientValue> mapA = {};
    final Map<String, NutrientValue> mapB = {};

    if (profileA != null) {
      for (final n in profileA.nutrients) {
        keys.add(n.key);
        mapA[n.key] = n;
      }
    }
    if (profileB != null) {
      for (final n in profileB.nutrients) {
        keys.add(n.key);
        mapB[n.key] = n;
      }
    }

    if (keys.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Nutritional details pending for both selections.',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    final header = textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w700,
      color: AppColors.darkGreen,
    );

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(4.5),
        1: FlexColumnWidth(3.5),
        2: FlexColumnWidth(3.5),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Text('Nutrient', style: header),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('Variety A', style: header),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('Variety B', style: header),
              ),
            ),
          ],
        ),
        for (final key in keys) ...[
          _buildRow(key, mapA[key], mapB[key]),
        ],
      ],
    );
  }

  TableRow _buildRow(
    String key,
    NutrientValue? valA,
    NutrientValue? valB,
  ) {
    final label = valA?.label ?? valB?.label ?? key;
    final unit = valA?.unit ?? valB?.unit ?? '';

    final textA = valA != null ? '${formatAmount(valA.amount)} $unit' : '—';
    final textB = valB != null ? '${formatAmount(valB.amount)} $unit' : '—';

    // Highlight higher nutrient if numerical
    final isHigherA = valA != null && valB != null && valA.amount > valB.amount;
    final isHigherB = valA != null && valB != null && valB.amount > valA.amount;

    return TableRow(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.outline)),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text(label, style: const TextStyle(fontSize: 13)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              textA,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHigherA ? FontWeight.w700 : FontWeight.normal,
                color: isHigherA ? AppColors.darkGreen : null,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              textB,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isHigherB ? FontWeight.w700 : FontWeight.normal,
                color: isHigherB ? AppColors.darkGreen : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VarietyOverviewCard extends StatelessWidget {
  const _VarietyOverviewCard({
    required this.variety,
    required this.profile,
    required this.tag,
  });

  final Variety variety;
  final NutritionProfile? profile;
  final String tag;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final verified = profile?.isVerified ?? false;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 12,
                  backgroundColor: AppColors.green,
                  foregroundColor: Colors.white,
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    variety.name,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkGreen,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ColorChip(colorHex: variety.colorHex, label: variety.grainColor),
            const SizedBox(height: 6),
            StatusBadge.dataStatus(verified: verified),
            const SizedBox(height: 8),
            Text(
              variety.description,
              style: textTheme.bodySmall,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Water Ratio:',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                      Text(
                        '1 : ${variety.waterRatio}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.darkGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Cook Time:',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                      Text(
                        '~${variety.cookingTimeMins} mins',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Market:',
                        style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                      Text(
                        variety.marketPriceRange,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warning,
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
