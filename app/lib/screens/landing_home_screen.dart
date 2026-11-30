import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../providers/app_data_provider.dart';
import '../providers/classifier_provider.dart';
import '../widgets/app_logo.dart';
import 'about_screen.dart';
import 'camera_screen.dart';
import 'main_shell.dart';

/// Dedicated Welcome / Landing Homepage shown after SplashScreen.
/// Showcases the project mission, interactive 3-slide feature tour, supported
/// varieties strip, How-It-Works steps, and direct entry to Dashboard or Scanner.
class LandingHomeScreen extends StatefulWidget {
  const LandingHomeScreen({super.key});

  @override
  State<LandingHomeScreen> createState() => _LandingHomeScreenState();
}

class _LandingHomeScreenState extends State<LandingHomeScreen> {
  final PageController _pageController = PageController(viewportFraction: 0.92);
  int _currentSlide = 0;

  static const List<_HeroSlideData> _slides = [
    _HeroSlideData(
      badge: 'AI COMPUTER VISION',
      title: 'Instant Rice & Corn\nVariety Recognition',
      description:
          'Powered by an on-device MobileNetV2 neural network trained on 4,000 local grain images—100% offline.',
      icon: Icons.center_focus_strong_rounded,
      accent: Color(0xFF10B981),
    ),
    _HeroSlideData(
      badge: 'DOST-FNRI VERIFIED',
      title: 'Official PhilFCT\nNutritional Profiles',
      description:
          'Every variety links to verified calories, protein, carbs, fiber, iron & vitamins with real-time serving scaling.',
      icon: Icons.pie_chart_rounded,
      accent: Color(0xFFF59E0B),
    ),
    _HeroSlideData(
      badge: 'SMART KITCHEN & DIET',
      title: 'Diet Finder, Price &\nLive Cooking Timer',
      description:
          'Match grains for Low-GI / Diabetic diets, check Cabadbaran market prices, and time your cooking perfectly.',
      icon: Icons.timer_rounded,
      accent: Color(0xFF38BDF8),
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _enterDashboard({int initialTab = 0}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => MainShell(initialIndex: initialTab),
      ),
    );
  }

  void _quickScan() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const MainShell()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const CameraScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final appData = context.watch<AppDataProvider>();
    final classifier = context.watch<ClassifierProvider>();
    final varieties = appData.varieties;

    return Scaffold(
      backgroundColor: AppColors.obsidian,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF071B13),
              Color(0xFF0C2E20),
              Color(0xFF081F16),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Brand Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Row(
                  children: [
                    const AppLogo(size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppInfo.appName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const Text(
                            'CSUCC • BSIT Capstone System',
                            style: TextStyle(
                              color: AppColors.goldLight,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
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
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.mintGlow.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: classifier.isDemoMode
                                  ? AppColors.gold
                                  : AppColors.emerald,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            classifier.isDemoMode ? 'Demo' : 'Offline AI',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'About Project',
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AboutScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.info_outline_rounded, size: 20),
                    ),
                  ],
                ),
              ),

              // Scrollable Landing Homepage Content
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
                  children: [
                    // Hero Welcome Title
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gold.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Text(
                              'WELCOME TO RICE GRAIN AI',
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Know Every Grain\non Your Table.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 31,
                              fontWeight: FontWeight.w900,
                              height: 1.12,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Classify 8 local Cabadbaran rice & corn varieties in seconds and unlock verified DOST-FNRI nutrition, smart diet matching, and cooking tools.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.74),
                              fontSize: 13.5,
                              height: 1.42,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Interactive 3-Slide Feature Carousel
                    SizedBox(
                      height: 192,
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: _slides.length,
                        onPageChanged: (idx) =>
                            setState(() => _currentSlide = idx),
                        itemBuilder: (context, index) {
                          final slide = _slides[index];
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: _FeatureSlideCard(slide: slide),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Animated Dot Indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final active = i == _currentSlide;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 24 : 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: active ? AppColors.gold : Colors.white24,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 22),

                    // Supported Local Varieties Pill Ribbon
                    if (varieties.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '8 LOCAL VARIETIES RECOGNIZED',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _enterDashboard(initialTab: 1),
                              child: const Text(
                                'Browse All →',
                                style: TextStyle(
                                  color: AppColors.mintGlow,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          scrollDirection: Axis.horizontal,
                          itemCount: varieties.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final v = varieties[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: colorFromHex(v.colorHex),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white38),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    v.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 22),
                    ],

                    // 3-Step "How It Works" Visual Strip
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'HOW IT WORKS IN 3 EASY STEPS',
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.7,
                              ),
                            ),
                            SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: _HowStep(
                                    num: '1',
                                    icon: Icons.photo_camera_outlined,
                                    label: 'Snap Grains',
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white30,
                                  size: 18,
                                ),
                                Expanded(
                                  child: _HowStep(
                                    num: '2',
                                    icon: Icons.memory_rounded,
                                    label: 'TFLite AI Scan',
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.white30,
                                  size: 18,
                                ),
                                Expanded(
                                  child: _HowStep(
                                    num: '3',
                                    icon: Icons.insights_rounded,
                                    label: 'FNRI & Cook',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Bottom Dual-CTA Dock
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.28),
                  border: Border(
                    top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.gold,
                          foregroundColor: AppColors.obsidian,
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: () => _enterDashboard(),
                        icon: const Icon(Icons.dashboard_customize_rounded, size: 20),
                        label: const Text(
                          'Enter App Dashboard',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 4,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.1),
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(54),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        onPressed: _quickScan,
                        icon: const Icon(Icons.camera_alt_rounded, size: 19),
                        label: const Text(
                          'Scan Now',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroSlideData {
  const _HeroSlideData({
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
  });

  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
}

class _FeatureSlideCard extends StatelessWidget {
  const _FeatureSlideCard({required this.slide});

  final _HeroSlideData slide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.13),
            Colors.white.withValues(alpha: 0.05),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: slide.accent.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(slide.icon, color: slide.accent, size: 22),
              ),
              const SizedBox(width: 10),
              Text(
                slide.badge,
                style: TextStyle(
                  color: slide.accent,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(
            slide.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
              height: 1.18,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            slide.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.76),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _HowStep extends StatelessWidget {
  const _HowStep({
    required this.num,
    required this.icon,
    required this.label,
  });

  final String num;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.emerald.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.mintGlow.withValues(alpha: 0.35),
            ),
          ),
          child: Icon(icon, color: AppColors.mintGlow, size: 20),
        ),
        const SizedBox(height: 6),
        Text(
          '$num. $label',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
