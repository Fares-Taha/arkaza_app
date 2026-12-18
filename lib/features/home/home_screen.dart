import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/translation_service.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/locale_provider.dart';
import 'property_list_content.dart';
import '../customers/customers_screen.dart';
import '../reports/reports_list_screen.dart';
import '../profile/profile_screen.dart';
import '../dashboard/ceo_dashboard_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final UserModel? user;
  final Widget child;

  const HomeScreen({super.key, required this.user, required this.child});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _currentIndex = 0;

  List<_NavDestination> get _salesDestinations => [
        const _NavDestination(
            icon: Icons.apartment, label: 'Properties', path: '/home'),
        const _NavDestination(
            icon: Icons.people, label: 'Customers', path: '/customers'),
        const _NavDestination(
            icon: Icons.assessment, label: 'Reports', path: '/reports'),
        const _NavDestination(
            icon: Icons.person, label: 'Profile', path: '/profile'),
      ];

  List<_NavDestination> get _ceoDestinations => [
        const _NavDestination(
            icon: Icons.dashboard, label: 'Dashboard', path: '/dashboard'),
        const _NavDestination(
            icon: Icons.apartment, label: 'Properties', path: '/home'),
        const _NavDestination(
            icon: Icons.people, label: 'Customers', path: '/customers'),
        const _NavDestination(
            icon: Icons.assessment, label: 'Reports', path: '/reports'),
        const _NavDestination(
            icon: Icons.person, label: 'Profile', path: '/profile'),
      ];

  List<_NavDestination> get _destinations =>
      widget.user?.isCEO == true ? _ceoDestinations : _salesDestinations;

  void _onTap(int index) {
    setState(() => _currentIndex = index);
    context.go(_destinations[index].path);
  }

  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Update current index based on current location
    _updateCurrentIndex();
  }

  void _updateCurrentIndex() {
    final location = GoRouterState.of(context).matchedLocation;
    for (int i = 0; i < _destinations.length; i++) {
      if (location == _destinations[i].path) {
        setState(() => _currentIndex = i);
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    AppColors.isDark = isDark;

    return Scaffold(
      backgroundColor: AppColors.gray900,
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        backgroundColor: AppColors.gray900,
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTap,
        indicatorColor: AppColors.accent.withOpacity(0.15),
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 64,
        destinations: _destinations
            .map((d) => NavigationDestination(
                  icon: Icon(d.icon, color: AppColors.gray400),
                  selectedIcon: Icon(d.icon, color: AppColors.accent),
                  label: d.label.tr,
                ))
            .toList(),
      ),
    );
  }
}

class _NavDestination {
  final IconData icon;
  final String label;
  final String path;

  const _NavDestination({
    required this.icon,
    required this.label,
    required this.path,
  });
}

// Pages shown within the ShellRoute

class PropertyListPage extends ConsumerWidget {
  const PropertyListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Delegate to the property list inside HomeScreen feature
    return const PropertyListContent();
  }
}

class CustomersPage extends ConsumerWidget {
  const CustomersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const CustomersListContent();
  }
}

class ReportsTabPage extends ConsumerWidget {
  const ReportsTabPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ReportsListContent();
  }
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const ProfileContent();
  }
}

class CeoDashboardPage extends ConsumerWidget {
  const CeoDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const CeoDashboardContent();
  }
}
