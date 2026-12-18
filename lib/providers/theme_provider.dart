import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/services/hive_service.dart';
import '../core/theme/app_colors.dart';

final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.light) {
    _loadTheme();
  }

  void _loadTheme() {
    final themeStr = HiveService.get(AppConstants.authBox, AppConstants.themeKey) as String?;
    if (themeStr == 'dark') {
      state = ThemeMode.dark;
      AppColors.isDark = true;
    } else {
      state = ThemeMode.light;
      AppColors.isDark = false;
    }
  }

  void toggleTheme() {
    if (state == ThemeMode.dark) {
      state = ThemeMode.light;
      AppColors.isDark = false;
      HiveService.put(AppConstants.authBox, AppConstants.themeKey, 'light');
    } else {
      state = ThemeMode.dark;
      AppColors.isDark = true;
      HiveService.put(AppConstants.authBox, AppConstants.themeKey, 'dark');
    }
  }
}
