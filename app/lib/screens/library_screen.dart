import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/variety.dart';
import '../providers/app_data_provider.dart';
import '../widgets/color_chip.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import 'compare_screen.dart';
import 'nutrition_screen.dart';

/// Reference library of the 8 local varieties with smart search & categorization.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.showBackButton = true});

  final bool showBackButton;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';

  static const List<String> _filters = [
    'All',
    'Red Rice',
    'Black Rice',
    'Japonica',
    'Glutinous (Pilit)',
    'Corn Grits (Mais)',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appData = context.watch<AppDataProvider>();
    final allVarieties = appData.varieties;
    final query = _searchController.text.trim().toLowerCase();

    final filtered = allVarieties.where((v) {
      final matchesQuery = query.isEmpty ||
          v.name.toLowerCase().contains(query) ||
          v.id.toLowerCase().contains(query) ||
          v.description.toLowerCase().contains(query) ||
          v.grainColor.toLowerCase().contains(query);

      if (!matchesQuery) return false;

      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'Red Rice') {
        return v.id == 'bea_red' || v.id == 'red_rice';
      }
      if (_selectedFilter == 'Black Rice') {
        return v.id == 'black_rice';
      }
      if (_selectedFilter == 'Japonica') {
        return v.id == 'japonica';
      }
      if (_selectedFilter == 'Glutinous (Pilit)') {
        return v.id == 'pure_pilit' || v.id == 'tapol_pilit';
      }
      if (_selectedFilter == 'Corn Grits (Mais)') {
        return v.id == 'rice_corn_white' || v.id == 'yellow_corn';
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Rice & Corn Library (${allVarieties.length})'),
        automaticallyImplyLeading: widget.showBackButton,
        actions: [
          IconButton(
            tooltip: 'Compare Varieties',
            icon: const Icon(Icons.compare_arrows_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CompareScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search and category chips header
            Container(
              color: AppColors.cream,
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search variety, grain color, or health trait…',
                      hintStyle: const TextStyle(fontSize: 13.5),
                      prefixIcon: const Icon(Icons.search_rounded, size: 22),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 38,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filters.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final filter = _filters[i];
                        final isSelected = _selectedFilter == filter;
                        return ChoiceChip(
                          label: Text(filter),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => _selectedFilter = filter);
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Varieties list
            Expanded(
              child: filtered.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off_outlined,
                      title: 'No matching varieties',
                      message: 'Try a different search term or category chip.',
                      actionLabel: 'Reset filters',
                      onAction: () {
                        _searchController.clear();
                        setState(() => _selectedFilter = 'All');
                      },
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final variety = filtered[index];
                        final profile = appData.profileFor(variety);
                        return _VarietyCard(
                          variety: variety,
                          nutritionVerified: profile?.isVerified ?? false,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VarietyCard extends StatelessWidget {
  const _VarietyCard({
    required this.variety,
    required this.nutritionVerified,
  });

  final Variety variety;
  final bool nutritionVerified;

  void _openNutrition(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NutritionScreen(variety: variety),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final swatch = colorFromHex(variety.colorHex);
    final isLightGrain = swatch.computeLuminance() > 0.55;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openNutrition(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: grain color avatar + title + color chip
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: swatch,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: Colors.black26, width: 1.2),
                    ),
                    child: Icon(
                      Icons.grain_rounded,
                      size: 22,
                      color: isLightGrain ? AppColors.darkGreen : Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          variety.name,
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.darkGreen,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          variety.evidenceNote,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ColorChip(
                    colorHex: variety.colorHex,
                    label: variety.grainColor,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                variety.description,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.38,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 12),

              // Quick specs strip: Price, Water Ratio, Cook Time
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _QuickSpec(
                      icon: Icons.payments_outlined,
                      text: variety.marketPriceRange,
                      color: AppColors.darkGreen,
                    ),
                    Container(width: 1, height: 16, color: AppColors.outline),
                    _QuickSpec(
                      icon: Icons.water_drop_outlined,
                      text: '1 : ${variety.waterRatio} water',
                      color: AppColors.green,
                    ),
                    Container(width: 1, height: 16, color: AppColors.outline),
                    _QuickSpec(
                      icon: Icons.timer_outlined,
                      text: '${variety.cookingTimeMins} mins',
                      color: AppColors.warning,
                    ),
                  ],
                ),
              ),

              if (variety.healthTags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  children: [
                    for (final tag in variety.healthTags.take(4))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.lightGreen,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          tag,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.darkGreen,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  StatusBadge.dataStatus(verified: nutritionVerified),
                  const Spacer(),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CompareScreen(
                          initialVarietyIdA: variety.id,
                        ),
                      ),
                    ),
                    icon: const Icon(Icons.compare_arrows_rounded, size: 16),
                    label: const Text('Compare', style: TextStyle(fontSize: 13)),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _openNutrition(context),
                    icon: const Icon(Icons.restaurant_menu_rounded, size: 16),
                    label: const Text('Nutrition', style: TextStyle(fontSize: 13)),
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

class _QuickSpec extends StatelessWidget {
  const _QuickSpec({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
