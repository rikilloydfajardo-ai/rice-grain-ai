import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/nutrition_profile.dart';
import '../models/variety.dart';
import '../providers/app_data_provider.dart';
import '../widgets/color_chip.dart';
import 'compare_screen.dart';
import 'nutrition_screen.dart';

/// Interactive Smart Diet & Grain Finder: recommends the best local rice or corn
/// varieties based on health, budget, or culinary goals using DOST-FNRI profiles.
class DietFinderScreen extends StatefulWidget {
  const DietFinderScreen({super.key});

  @override
  State<DietFinderScreen> createState() => _DietFinderScreenState();
}

class _DietGoal {
  const _DietGoal({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

class _DietFinderScreenState extends State<DietFinderScreen> {
  static const List<_DietGoal> _goals = [
    _DietGoal(
      id: 'diabetic',
      title: 'Diabetic / Low GI',
      subtitle: 'Slower blood-sugar rise & fiber rich',
      icon: Icons.favorite_rounded,
      color: Color(0xFFE11D48),
    ),
    _DietGoal(
      id: 'antioxidant',
      title: 'High Antioxidants',
      subtitle: 'Anthocyanins & pigmented bran',
      icon: Icons.auto_awesome_rounded,
      color: Color(0xFF7C3AED),
    ),
    _DietGoal(
      id: 'budget',
      title: 'Budget-Friendly',
      subtitle: 'Most affordable daily staples',
      icon: Icons.savings_rounded,
      color: Color(0xFF157A52),
    ),
    _DietGoal(
      id: 'kakanin',
      title: 'Kakanin & Sticky',
      subtitle: 'Best for biko, puto maya & suman',
      icon: Icons.bakery_dining_rounded,
      color: Color(0xFFD97706),
    ),
    _DietGoal(
      id: 'quick',
      title: 'Fast Cooking',
      subtitle: 'Ready on the table in 20–25 mins',
      icon: Icons.bolt_rounded,
      color: Color(0xFF0284C7),
    ),
  ];

  String _selectedGoalId = 'diabetic';

  List<_ScoredVariety> _rankVarieties(
    List<Variety> varieties,
    AppDataProvider appData,
  ) {
    final scored = <_ScoredVariety>[];

    for (final v in varieties) {
      final profile = appData.profileFor(v);
      final tags = v.healthTags.join(' ').toLowerCase();
      final desc = v.description.toLowerCase();
      int score = 40;
      String reason = 'Balanced local staple grain';

      switch (_selectedGoalId) {
        case 'diabetic':
          if (tags.contains('diabetic') || tags.contains('low glycemic') || tags.contains('low gi')) {
            score += 45;
            reason = 'Low glycemic index & sustained satiety';
          }
          if (tags.contains('fiber') || desc.contains('fiber')) {
            score += 12;
          }
          if (v.id == 'black_rice' || v.id == 'rice_corn_white' || v.id == 'bea_red') {
            score += 5;
          }
        case 'antioxidant':
          if (v.id == 'black_rice') {
            score = 99;
            reason = 'Highest anthocyanin antioxidant bran';
          } else if (v.id == 'tapol_pilit') {
            score = 93;
            reason = 'Rich natural purple flavonoid pigment';
          } else if (v.id == 'red_rice' || v.id == 'bea_red') {
            score = 88;
            reason = 'Undermilled red bran packed with minerals';
          } else if (v.id == 'yellow_corn') {
            score = 82;
            reason = 'Natural beta-carotene, lutein & zeaxanthin';
          } else {
            score = 52;
            reason = 'Well-milled white grain (lower pigment)';
          }
        case 'budget':
          // Lower price = higher score
          score = (120 - v.avgPricePerKg).round().clamp(40, 99);
          reason = 'Avg ₱${v.avgPricePerKg.toStringAsFixed(0)}/kg (${v.marketPriceRange})';
        case 'kakanin':
          if (v.id == 'pure_pilit') {
            score = 99;
            reason = 'Maximum stickiness for biko, suman & puto maya';
          } else if (v.id == 'tapol_pilit') {
            score = 96;
            reason = 'Authentic aromatic purple glutinous kakanin';
          } else if (v.id == 'japonica') {
            score = 78;
            reason = 'Tender & slightly clingy table texture';
          } else {
            score = 45;
            reason = 'Non-glutinous everyday grain';
          }
        case 'quick':
          score = (115 - (v.cookingTimeMins * 1.4)).round().clamp(45, 99);
          reason = 'Cooks in ~${v.cookingTimeMins} mins (1:${v.waterRatio} water)';
      }

      scored.add(
        _ScoredVariety(
          variety: v,
          profile: profile,
          score: score.clamp(1, 99),
          reason: reason,
        ),
      );
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored;
  }

  @override
  Widget build(BuildContext context) {
    final appData = context.watch<AppDataProvider>();
    final ranked = _rankVarieties(appData.varieties, appData);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Diet & Grain Finder'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            // Hero Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: AppGradients.obsidianHero,
                boxShadow: AppShadows.elevated,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_awesome_rounded, size: 14, color: AppColors.goldLight),
                        SizedBox(width: 6),
                        Text(
                          'PERSONALIZED RECOMMENDER',
                          style: TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'What is your meal or health goal today?',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select a priority below to rank all 8 local varieties by DOST-FNRI nutrition, cooking time, and Cabadbaran market price.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Interactive Goal Selector Carousel
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _goals.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final goal = _goals[index];
                  final selected = goal.id == _selectedGoalId;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedGoalId = goal.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 150,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.obsidian : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppColors.emerald : AppColors.outline,
                          width: selected ? 2 : 1,
                        ),
                        boxShadow: selected ? AppShadows.soft : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: selected
                                  ? Colors.white.withValues(alpha: 0.14)
                                  : goal.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(
                              goal.icon,
                              size: 18,
                              color: selected ? AppColors.mintGlow : goal.color,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            goal.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: selected ? Colors.white : AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            goal.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              color: selected
                                  ? Colors.white70
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Ranked Recommendations List
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Top Recommended Matches',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppColors.obsidian,
                  ),
                ),
                Text(
                  'Best → Lowest',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            for (var i = 0; i < ranked.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _RecommendationCard(
                rank: i + 1,
                item: ranked[i],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScoredVariety {
  const _ScoredVariety({
    required this.variety,
    required this.profile,
    required this.score,
    required this.reason,
  });

  final Variety variety;
  final NutritionProfile? profile;
  final int score;
  final String reason;
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.rank, required this.item});

  final int rank;
  final _ScoredVariety item;

  @override
  Widget build(BuildContext context) {
    final v = item.variety;
    final isTop = rank == 1;
    final swatch = colorFromHex(v.colorHex);

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: isTop ? AppColors.green : AppColors.outline,
          width: isTop ? 1.8 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => NutritionScreen(variety: v)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: swatch,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black26),
                    ),
                    child: Center(
                      child: Text(
                        '#$rank',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          color: swatch.computeLuminance() > 0.55
                              ? AppColors.obsidian
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: AppColors.obsidian,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.reason,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isTop ? AppColors.obsidian : AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${item.score}% Fit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: isTop ? AppColors.mintGlow : AppColors.darkGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ColorChip(colorHex: v.colorHex, label: v.grainColor),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.goldLight,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      v.marketPriceRange,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CompareScreen(initialVarietyIdA: v.id),
                        ),
                      ),
                      icon: const Icon(Icons.compare_arrows_rounded, size: 16),
                      label: const Text('Compare', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                        backgroundColor: AppColors.green,
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => NutritionScreen(variety: v),
                        ),
                      ),
                      icon: const Icon(Icons.restaurant_menu_rounded, size: 16),
                      label: const Text('Nutrition', style: TextStyle(fontSize: 13)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
