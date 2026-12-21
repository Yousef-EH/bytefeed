import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../favorites/favorites_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const int _homeIndex = 0;
  static const int _favoritesIndex = 1;

  int _selectedIndex = _homeIndex;

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();

    // Create the tab screens once to preserve their state.
    _screens = [
      const HomeScreen(),
      FavoritesScreen(
        onBrowse: _goToHome,
      ),
      ProfileScreen(
        onOpenFavorites: _goToFavorites,
      ),
    ];
  }

  // Select a navigation tab and dismiss the keyboard.
  void _selectTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();

    if (_selectedIndex == index) {
      return;
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  // Return to Home from the empty Favorites screen.
  void _goToHome() {
    _selectTab(_homeIndex);
  }

  // Open saved stories directly from Profile.
  void _goToFavorites() {
    _selectTab(_favoritesIndex);
  }

  // Disable Hero animations and animation tickers for inactive tabs.
  Widget _buildScreen(int index) {
    final isSelected = _selectedIndex == index;

    return HeroMode(
      enabled: isSelected,
      child: TickerMode(
        enabled: isSelected,
        child: _screens[index],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final keyboardVisible =
        MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope<Object?>(
      canPop: _selectedIndex == _homeIndex,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }

        if (_selectedIndex != _homeIndex) {
          _goToHome();
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: IndexedStack(
          index: _selectedIndex,
          children: List<Widget>.generate(
            _screens.length,
            _buildScreen,
          ),
        ),
        bottomNavigationBar: keyboardVisible
            ? null
            : DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(
                    top: BorderSide(
                      color: colors.outlineVariant,
                      width: 0.6,
                    ),
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  animationDuration: AppConstants.animationDuration,
                  backgroundColor: Colors.transparent,
                  indicatorColor: colors.primaryContainer,
                  elevation: 0,
                  height: 72,
                  labelBehavior:
                      NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(
                        Icons.home_outlined,
                      ),
                      selectedIcon: Icon(
                        Icons.home_rounded,
                      ),
                      label: 'Home',
                      tooltip: 'Browse news',
                    ),
                    NavigationDestination(
                      icon: Icon(
                        Icons.bookmark_border_rounded,
                      ),
                      selectedIcon: Icon(
                        Icons.bookmark_rounded,
                      ),
                      label: 'Favorites',
                      tooltip: 'Saved stories',
                    ),
                    NavigationDestination(
                      icon: Icon(
                        Icons.person_outline_rounded,
                      ),
                      selectedIcon: Icon(
                        Icons.person_rounded,
                      ),
                      label: 'Profile',
                      tooltip: 'Your profile',
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}