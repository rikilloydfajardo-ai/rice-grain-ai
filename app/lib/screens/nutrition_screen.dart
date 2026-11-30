import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/nutrition_profile.dart';
import '../models/variety.dart';
import '../providers/app_data_provider.dart';
import '../widgets/cooking_calculator.dart';
import '../widgets/macro_gauge.dart';
import '../widgets/price_calculator.dart';
import '../widgets/status_badge.dart';
import 'compare_screen.dart';
import 'kitchen_hub_screen.dart';

const String _pendingMessage =
    'Nutritional data not yet available — to be verified from FNRI/PhilRice.';

/// Modernized Nutrition Facts screen with Obsidian-Jade Hero Header, interactive
/// gram serving calculator, visual macro summary, and DOST-FNRI verification table.
class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key, required this.variety});

  final Variety variety;

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  static const List<int> _quickServings = [50, 100, 150, 200];
  static const double _maxGrams = 100000;

  final TextEditingController _gramsController =
      TextEditingController(text: '100');

  double? _grams = 100;

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  void _onGramsChanged(String text) {
    final value = double.tryParse(text.trim());
    setState(() {
      _grams = (value != null && value > 0 && value <= _maxGrams) ? value : null;
    });
  }

  void _setQuickServing(int grams) {
    _gramsController.text = '$grams';
    FocusScope.of(context).unfocus();
    setState(() => _grams = grams.toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final variety = widget.variety;
    final profile = context.watch<AppDataProvider>().profileFor(variety);
    final textTheme = Theme.of(context).textTheme;
    final swatch = colorFromHex(variety.colorHex);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.obsidian,
        foregroundColor: Colors.white,
        title: const Text(
          'Nutritional Profile',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          IconButton(
            tooltip: 'Open Cooking Timer',
            icon: const Icon(Icons.timer_outlined, color: AppColors.goldLight),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KitchenHubScreen(initialVarietyId: variety.id),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Compare Variety',
            icon: const Icon(Icons.compare_arrows_rounded, color: Colors.white),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CompareScreen(initialVarietyIdA: variety.id),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Curved Obsidian-Jade Variety Hero Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            decoration: const BoxDecoration(
              gradient: AppGradients.obsidianHero,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: swatch,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.white38, width: 1.5),
                      ),
                      child: Icon(
                        Icons.grain_rounded,
                        color: swatch.computeLuminance() > 0.55
                            ? AppColors.obsidian
                            : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            variety.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${variety.grainColor} • ${variety.marketPriceRange}',
                            style: const TextStyle(
                              color: AppColors.mintGlow,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge.dataStatus(
                      verified: profile?.isVerified ?? false,
                    ),
                  ],
                ),
                if (profile != null && profile.hasValues) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 15,
                          color: AppColors.goldLight,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Reference: ${profile.foodName}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Body Cards
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
            child: Column(
              children: [
                if (variety.nutritionNote != null) ...[
                  _InfoBox(text: variety.nutritionNote!),
                  const SizedBox(height: 12),
                ],

                if (profile == null || !profile.hasValues)
                  _InfoBox(
                    text: profile?.note ?? _pendingMessage,
                    icon: Icons.hourglass_empty_rounded,
                  )
                else ...[
                  _buildCalculator(textTheme),
                  const SizedBox(height: 12),
                  _buildMacroHighlights(profile, textTheme),
                  const SizedBox(height: 12),
                  MacroGauge(
                    variety: variety,
                    profile: profile,
                    servingGrams: _grams ?? 100.0,
                  ),
                  const SizedBox(height: 12),
                  _buildTable(profile, textTheme),
                ],
                const SizedBox(height: 12),

                CookingCalculator(variety: variety),
                const SizedBox(height: 12),

                PriceEstimator(variety: variety),
                const SizedBox(height: 12),

                // Official Source Card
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
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.verified_user_outlined,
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
                                'OFFICIAL DATA SOURCE',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                  color: AppColors.green,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile?.source ??
                                    'To be verified from DOST-FNRI PhilFCT / PhilRice',
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (profile != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Basis: ${profile.basis}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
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
        ],
      ),
    );
  }

  Widget _buildCalculator(TextTheme textTheme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.scale_outlined,
                  size: 19,
                  color: AppColors.green,
                ),
                const SizedBox(width: 8),
                Text(
                  'Serving Weight Calculator',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.obsidian,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _gramsController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText: 'Serving size (raw grain)',
                suffixText: 'grams',
                errorText:
                    _grams == null ? 'Enter a weight above 0 grams' : null,
              ),
              onChanged: _onGramsChanged,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final grams in _quickServings)
                  ChoiceChip(
                    label: Text('$grams g'),
                    selected: _grams == grams,
                    onSelected: (_) => _setQuickServing(grams),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroHighlights(NutritionProfile profile, TextTheme textTheme) {
    final grams = _grams ?? 100.0;
    final map = {for (final n in profile.nutrients) n.key: n};

    final energy = map['energy'];
    final protein = map['protein'];
    final carbs = map['carbohydrate'];
    final fiber = map['dietary_fiber'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.gold,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  'Key Macros (${formatAmount(grams)} g serving)',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.obsidian,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MiniMacro(
                    title: 'Energy',
                    val: energy != null
                        ? '${formatAmount(energy.amountFor(grams))} kcal'
                        : '—',
                    icon: Icons.bolt_rounded,
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniMacro(
                    title: 'Protein',
                    val: protein != null
                        ? '${formatAmount(protein.amountFor(grams))} g'
                        : '—',
                    icon: Icons.fitness_center_rounded,
                    color: AppColors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _MiniMacro(
                    title: 'Carbs',
                    val: carbs != null
                        ? '${formatAmount(carbs.amountFor(grams))} g'
                        : '—',
                    icon: Icons.grain_rounded,
                    color: AppColors.obsidian,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MiniMacro(
                    title: 'Fiber',
                    val: fiber != null
                        ? '${formatAmount(fiber.amountFor(grams))} g'
                        : '—',
                    icon: Icons.eco_rounded,
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTable(NutritionProfile profile, TextTheme textTheme) {
    final grams = _grams;
    final servingHeader =
        grams == null ? 'Per serving' : 'Per ${formatAmount(grams)} g';
    final header = textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w800,
      color: AppColors.obsidian,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Table(
          columnWidths: const {
            0: FlexColumnWidth(5),
            1: FlexColumnWidth(4),
            2: FlexColumnWidth(4),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(10),
              ),
              children: [
                _cell(Text('  Nutrient', style: header)),
                _cell(Text('Per 100 g', style: header), alignEnd: true),
                _cell(Text('$servingHeader  ', style: header), alignEnd: true),
              ],
            ),
            for (final nutrient in profile.nutrients)
              TableRow(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.outline)),
                ),
                children: [
                  _cell(Text(nutrient.label)),
                  _cell(
                    Text('${formatAmount(nutrient.amount)} ${nutrient.unit}'),
                    alignEnd: true,
                  ),
                  _cell(
                    Text(
                      grams == null
                          ? '—'
                          : '${formatAmount(nutrient.amountFor(grams))} '
                              '${nutrient.unit}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkGreen,
                      ),
                    ),
                    alignEnd: true,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(Widget child, {bool alignEnd = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9.5, horizontal: 2),
      child: Align(
        alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
        child: child,
      ),
    );
  }
}

class _MiniMacro extends StatelessWidget {
  const _MiniMacro({
    required this.title,
    required this.val,
    required this.icon,
    required this.color,
  });

  final String title;
  final String val;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.outline),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  val,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: AppColors.obsidian,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.text, this.icon = Icons.info_outline_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.38,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
