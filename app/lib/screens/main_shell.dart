import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'camera_screen.dart';
import 'compare_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'library_screen.dart';

/// Root navigation shell with modern Obsidian-Gold floating Scan button & sleek pill bottom dock.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _currentIndex = widget.initialIndex;

  void _onTabTapped(int index) {
    if (_currentIndex != index) {
      setState(() => _currentIndex = index);
    }
  }

  void _openCamera() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const CameraScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(onNavigateTab: _onTabTapped),
          const LibraryScreen(showBackButton: false),
          const CompareScreen(showBackButton: false),
          const HistoryScreen(showBackButton: false),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Semantics(
        button: true,
        label: 'Scan Rice Grains',
        child: Container(
          height: 68,
          width: 68,
          margin: const EdgeInsets.only(top: 22),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppGradients.warmGold,
            border: Border.all(color: Colors.white, width: 3.5),
            boxShadow: AppShadows.goldGlow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _openCamera,
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.center_focus_strong_rounded,
                    color: AppColors.obsidian,
                    size: 27,
                  ),
                  Text(
                    'SCAN',
                    style: TextStyle(
                      color: AppColors.obsidian,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.obsidian.withValues(alpha: 0.09),
              blurRadius: 22,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: BottomAppBar(
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox(
            height: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavTabItem(
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  label: 'Dashboard',
                  selected: _currentIndex == 0,
                  onTap: () => _onTabTapped(0),
                ),
                _NavTabItem(
                  icon: Icons.menu_book_outlined,
                  activeIcon: Icons.menu_book_rounded,
                  label: 'Library',
                  selected: _currentIndex == 1,
                  onTap: () => _onTabTapped(1),
                ),
                const SizedBox(width: 58),
                _NavTabItem(
                  icon: Icons.compare_arrows_rounded,
                  activeIcon: Icons.compare_arrows_rounded,
                  label: 'Compare',
                  selected: _currentIndex == 2,
                  onTap: () => _onTabTapped(2),
                ),
                _NavTabItem(
                  icon: Icons.history_rounded,
                  activeIcon: Icons.history_rounded,
                  label: 'History',
                  selected: _currentIndex == 3,
                  onTap: () => _onTabTapped(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.obsidian : AppColors.textSecondary;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 14 : 8,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.lightGreen : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                selected ? activeIcon : icon,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
