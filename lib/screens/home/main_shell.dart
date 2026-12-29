import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/app_colors.dart';
import '../health/health_history_screen.dart';
import '../pets/my_pets_screen.dart';
import '../settings/preferences_screen.dart';
import 'home_screen.dart';
import '../../l10n/app_strings.dart';
import '../../services/notification_service.dart';
import '../../services/last_selection_service.dart';

/// The main app layout after sign-in, with the bottom navigation bar.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // 0 = Home, 1 = Health, 2 = Pets, 3 = Profile
  int _currentIndex = 0;
  static const int _tabCount = 4;

  final LastSelectionService _lastSelection = LastSelectionService();

  /// True once the user taps a tab, so a late restore does not undo it
  bool _tabTapped = false;
  /// The signed-in user; the last tab is saved per user.
  String? _uid;

  @override
  void initState() {
    super.initState();
    // Ask for notification permission once the user is signed in
    // The system shows the dialog only the first time
    NotificationService.instance.requestPermission();
    _uid = context.read<AuthProvider>().uid;
    _restoreTab();
  }

  /// Opens the tab the user was on last time
  Future<void> _restoreTab() async {
    final uid = _uid;
    if (uid == null) return;
    final index = await _lastSelection.loadTab(uid, _tabCount);
    if (!mounted || _tabTapped || index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
    });
  }

  void _selectTab(int index) {
    _tabTapped = true;
    setState(() {
      _currentIndex = index;
    });
    final uid = _uid;
    if (uid != null) _lastSelection.saveTab(uid, index);
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the tabs and the bottom bar when theme or language changes.
    context.watch<SettingsProvider>();
    // The tabs are created again on every build, so each tab
    // always shows the current active pet.
    final tabs = [
      const HomeScreen(),
      const HealthHistoryScreen(),
      const MyPetsScreen(),
      const PreferencesScreen(),
    ];

    return Scaffold(
      body: tabs[_currentIndex],
      // Thin line above the bar, as in the Figma design.
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.navBorder)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _selectTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: AppColors.navBackground,
          elevation: 0,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.navInactive,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w800),
          items: [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              label: AppStrings.get('home'),
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border),
              label: AppStrings.get('health'),
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.pets),
              label: AppStrings.get('pets'),
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: AppStrings.get('profile'),
            ),
          ],
        ),
      ),
    );
  }
}
