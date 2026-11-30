import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../models/scan_result.dart';
import '../models/variety.dart';
import '../providers/app_data_provider.dart';
import '../providers/classifier_provider.dart';
import '../providers/history_provider.dart';
import '../widgets/app_logo.dart';
import '../widgets/demo_banner.dart';
import 'about_screen.dart';
import 'camera_screen.dart';
import 'compare_screen.dart';
import 'diet_finder_screen.dart';
import 'history_screen.dart';
import 'kitchen_hub_screen.dart';
import 'landing_home_screen.dart';
import 'library_screen.dart';
import 'nutrition_screen.dart';
import 'photo_guide_screen.dart';
import 'preview_screen.dart';
import 'result_screen.dart';

/// Fascinating Obsidian-Jade & Harvest-Gold Homepage with full-bleed AI Scanner Hero,
/// live filterable variety explorer, Smart Diet Finder, Kitchen Hub & Timer, and daily FNRI tips.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onNavigateTab});

  final void Function(int index)? onNavigateTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _homeCategory = 'All';
  int _tipIndex = 0;

  static const List<String> _categories = [
    'All',
    'Pigmented',
    'White & Japonica',
    'Glutinous',
    'Corn Grits',
  ];

  static const List<Map<String, String>> _fnriTips = [
    {
      'title': 'Anthocyanin Powerhouse',
      'body':
          'Black Rice & Tapol Pilit keep their deep purple bran layer intact—packed with heart-healthy antioxidants.',
    },
    {
      'title': 'Low-GI Visayas/Mindanao Staple',
      'body':
          'Rice Corn White (Bugas Mais) is 0% gluten and naturally lower in glycemic index—great for sustained energy.',
    },
    {
      'title': 'Perfect Water Ratio Secret',
      'body':
          'Soaking Red Rice or Black Rice for 20–30 minutes before cooking softens the whole-grain bran evenly.',
    },
    {
      'title': 'Golden Carotenoids',
      'body':
          'Yellow Corn grits contain lutein, zeaxanthin, and beta-carotene (Vitamin A precursor) for eye health.',
    },
  ];

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 18) return 'Good Afternoon';
    return 'Good Evening';
  }

  Future<void> _pickFromGallery(BuildContext context) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => PreviewScreen(
            imagePath: picked.path,
            fromCamera: false,
          ),
        ),
      );
    } on PlatformException catch (error) {
      debugPrint('Gallery pick failed: $error');
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open the gallery. Please allow photo access and try again.',
          ),
        ),
      );
    }
  }

  List<Variety> _filteredVarieties(List<Variety> all) {
    if (_homeCategory == 'All') return all;
    return all.where((v) {
      switch (_homeCategory) {
        case 'Pigmented':
          return v.id == 'black_rice' ||
              v.id == 'red_rice' ||
              v.id == 'bea_red' ||
              v.id == 'tapol_pilit';
        case 'White & Japonica':
          return v.id == 'japonica' || v.id == 'bea_red';
        case 'Glutinous':
          return v.id == 'pure_pilit' || v.id == 'tapol_pilit';
        case 'Corn Grits':
          return v.id == 'rice_corn_white' || v.id == 'yellow_corn';
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final classifier = context.watch<ClassifierProvider>();
    final appData = context.watch<AppDataProvider>();
    final history = context.watch<HistoryProvider>();

    final isDemo = classifier.isDemoMode;
    final latestScan = history.scans.isNotEmpty ? history.scans.first : null;
    final filteredVarieties = _filteredVarieties(appData.varieties);
    final avgPrice = appData.varieties.isEmpty
        ? 60
        : (appData.varieties
                    .map((v) => v.avgPricePerKg)
                    .reduce((a, b) => a + b) /
                appData.varieties.length)
            .round();
    final currentTip = _fnriTips[_tipIndex % _fnriTips.length];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // 1. Full-Bleed Curved Obsidian-Jade Hero Homepage Header
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: AppGradients.obsidianHero,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(34),
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    // Ambient glowing circles inside the dark hero
                    Positioned(
                      top: -40,
                      right: -30,
                      child: Container(
                        width: 170,
                        height: 170,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.emerald.withValues(alpha: 0.14),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -20,
                      left: -30,
                      child: Container(
                        width: 140,
                        height: 140,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.gold.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Bar: New Logo + Greeting + About
                          Row(
                            children: [
                              const AppLogo(size: 50),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          _greeting().toUpperCase(),
                                          style: const TextStyle(
                                            color: AppColors.mintGlow,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 0.9,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.gold
                                                .withValues(alpha: 0.22),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                              color: AppColors.gold
                                                  .withValues(alpha: 0.45),
                                            ),
                                          ),
                                          child: const Text(
                                            'CSUCC',
                                            style: TextStyle(
                                              color: AppColors.goldLight,
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      AppInfo.appName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Open Welcome Homepage',
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.1),
                                  foregroundColor: AppColors.goldLight,
                                ),
                                onPressed: () => Navigator.of(context)
                                    .pushReplacement(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const LandingHomeScreen(),
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.auto_awesome_mosaic_rounded,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'About Capstone Project',
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.white.withValues(alpha: 0.1),
                                  foregroundColor: Colors.white,
                                ),
                                onPressed: () =>
                                    _open(context, const AboutScreen()),
                                icon: const Icon(
                                  Icons.info_outline_rounded,
                                  size: 20,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          if (isDemo) ...[
                            const DemoBanner(),
                            const SizedBox(height: 14),
                          ],

                          // Status pill + Hero Headline
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isDemo
                                      ? Icons.science_outlined
                                      : Icons.verified_rounded,
                                  color: AppColors.mintGlow,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isDemo
                                      ? 'DEMO MODE ACTIVE'
                                      : 'ON-DEVICE TFLITE AI • OFFLINE READY',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Scan & Discover Your\nLocal Rice Grains',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Instant AI classification, DOST-FNRI nutrition facts, cooking timer & Cabadbaran market pricing.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.76),
                              fontSize: 12.5,
                              height: 1.38,
                            ),
                          ),
                          const SizedBox(height: 18),

                          // Dual-Action AI Scanner Deck
                          Row(
                            children: [
                              Expanded(
                                flex: 6,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.gold,
                                    foregroundColor: AppColors.obsidian,
                                    minimumSize: const Size.fromHeight(52),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: () =>
                                      _open(context, const CameraScreen()),
                                  icon: const Icon(
                                    Icons.photo_camera_rounded,
                                    size: 20,
                                  ),
                                  label: const Text(
                                    'Live AI Scan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 5,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.12),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size.fromHeight(52),
                                    side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.28),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: () => _pickFromGallery(context),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 19,
                                  ),
                                  label: const Text(
                                    'Gallery',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Compact Glassmorphic Live Metrics Bar
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _HeroStat(
                                  value: '${appData.varieties.length}',
                                  label: 'Varieties',
                                ),
                                _HeroDivider(),
                                _HeroStat(
                                  value: '${history.scans.length}',
                                  label: 'Scans',
                                ),
                                _HeroDivider(),
                                _HeroStat(
                                  value: '₱$avgPrice/kg',
                                  label: 'Avg Market',
                                ),
                                _HeroDivider(),
                                const _HeroStat(
                                  value: 'FNRI',
                                  label: 'Verified',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Main Homepage Body
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Featured Spotlight Banner: Smart Diet & Grain Finder
                _DietSpotlightBanner(
                  onTap: () => _open(context, const DietFinderScreen()),
                ),
                const SizedBox(height: 22),

                // Latest Scan Banner (when available)
                if (latestScan != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Recent Activity',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.obsidian,
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: AppColors.green,
                        ),
                        onPressed: () {
                          if (widget.onNavigateTab != null) {
                            widget.onNavigateTab!(3);
                          } else {
                            _open(context, const HistoryScreen());
                          }
                        },
                        child: Text(
                          'History (${history.scans.length}) →',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  _LatestScanCard(
                    scan: latestScan,
                    variety: appData.varietyById(latestScan.top.label),
                  ),
                  const SizedBox(height: 22),
                ],

                // Smart Features 2x2 Interactive Bento Hub
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Smart Features',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.obsidian,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '4 Tools Ready',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.darkGreen,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FeatureBentoCard(
                        icon: Icons.favorite_rounded,
                        title: 'Diet Finder',
                        subtitle: 'Best grain for health',
                        accentColor: const Color(0xFFE11D48),
                        bgTint: const Color(0xFFFFE4E6),
                        isNew: true,
                        onTap: () => _open(context, const DietFinderScreen()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FeatureBentoCard(
                        icon: Icons.timer_rounded,
                        title: 'Kitchen Hub',
                        subtitle: 'Water, cost & timer',
                        accentColor: const Color(0xFF0284C7),
                        bgTint: const Color(0xFFE0F2FE),
                        isNew: true,
                        onTap: () => _open(context, const KitchenHubScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FeatureBentoCard(
                        icon: Icons.compare_arrows_rounded,
                        title: 'Compare',
                        subtitle: 'Side-by-side FNRI',
                        accentColor: AppColors.warning,
                        bgTint: AppColors.goldLight,
                        onTap: () {
                          if (widget.onNavigateTab != null) {
                            widget.onNavigateTab!(2);
                          } else {
                            _open(context, const CompareScreen());
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FeatureBentoCard(
                        icon: Icons.camera_enhance_rounded,
                        title: 'Photo Guide',
                        subtitle: 'Pro scanning tips',
                        accentColor: AppColors.green,
                        bgTint: AppColors.lightGreen,
                        onTap: () => _open(context, const PhotoGuideScreen()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Live Filterable Local Varieties Explorer right on Homepage
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Explore Local Varieties',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: AppColors.obsidian,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.green,
                      ),
                      onPressed: () {
                        if (widget.onNavigateTab != null) {
                          widget.onNavigateTab!(1);
                        } else {
                          _open(context, const LibraryScreen());
                        }
                      },
                      child: const Text(
                        'Full Library →',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final cat = _categories[i];
                      return ChoiceChip(
                        label: Text(cat),
                        selected: _homeCategory == cat,
                        onSelected: (selected) {
                          if (selected) setState(() => _homeCategory = cat);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 164,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: filteredVarieties.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final v = filteredVarieties[index];
                      return _VarietyShowcaseCard(
                        variety: v,
                        onTap: () =>
                            _open(context, NutritionScreen(variety: v)),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),

                // Interactive Daily DOST-FNRI Grain Insight Card
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() => _tipIndex++),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: AppColors.goldLight,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.lightbulb_rounded,
                              color: AppColors.warning,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'GRAIN INSIGHT',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.7,
                                        color: AppColors.warning,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      'Tap for next →',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  currentTip['title']!,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.obsidian,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  currentTip['body']!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary,
                                    height: 1.38,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      color: Colors.white.withValues(alpha: 0.16),
    );
  }
}

class _DietSpotlightBanner extends StatelessWidget {
  const _DietSpotlightBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: AppGradients.warmGold,
        boxShadow: AppShadows.goldGlow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.obsidian.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Not sure which rice to buy?',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Try Smart Diet Finder — match grains by Low GI, Antioxidants, Budget or Kakanin.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LatestScanCard extends StatelessWidget {
  const _LatestScanCard({required this.scan, required this.variety});

  final ScanResult scan;
  final Variety variety;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ResultScreen(result: scan, fromHistory: true),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(scan.imagePath),
                  width: 58,
                  height: 58,
                  cacheWidth: 180,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 58,
                    height: 58,
                    color: AppColors.lightGreen,
                    child: const Icon(
                      Icons.grain_rounded,
                      color: AppColors.green,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            variety.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                              color: AppColors.obsidian,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: scan.isConfident
                                ? AppColors.lightGreen
                                : AppColors.warningBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            formatPercent(scan.top.confidence),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: scan.isConfident
                                  ? AppColors.darkGreen
                                  : AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${variety.grainColor} • ${formatDateTime(scan.createdAt)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureBentoCard extends StatelessWidget {
  const _FeatureBentoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.bgTint,
    required this.onTap,
    this.isNew = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color bgTint;
  final VoidCallback onTap;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: bgTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accentColor, size: 22),
                  ),
                  const Spacer(),
                  if (isNew)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.obsidian,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'NEW',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.mintGlow,
                          letterSpacing: 0.5,
                        ),
                      ),
                    )
                  else
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 18,
                      color: AppColors.textSecondary.withValues(alpha: 0.6),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: AppColors.obsidian,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VarietyShowcaseCard extends StatelessWidget {
  const _VarietyShowcaseCard({required this.variety, required this.onTap});

  final Variety variety;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final swatch = colorFromHex(variety.colorHex);
    return SizedBox(
      width: 172,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: swatch,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: Colors.black26, width: 1.2),
                      ),
                      child: Icon(
                        Icons.grain_rounded,
                        size: 18,
                        color: swatch.computeLuminance() > 0.55
                            ? AppColors.obsidian
                            : Colors.white,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '₱${variety.avgPricePerKg.toStringAsFixed(0)}/kg',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  variety.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14.5,
                    color: AppColors.obsidian,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${variety.cookingTimeMins}m cook • 1:${variety.waterRatio} water',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                if (variety.healthTags.isNotEmpty)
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
                      variety.healthTags.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.darkGreen,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
