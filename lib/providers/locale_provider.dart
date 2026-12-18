import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_constants.dart';
import '../core/services/hive_service.dart';
import '../core/services/translation_service.dart';

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  return LocaleNotifier();
});

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(const Locale('en')) {
    _loadLocale();
  }

  void _loadLocale() {
    final langCode =
        HiveService.get(AppConstants.authBox, 'language_key') as String?;
    if (langCode == 'ar') {
      state = const Locale('ar');
      LanguageService.currentLocaleCode = 'ar';
    } else {
      state = const Locale('en');
      LanguageService.currentLocaleCode = 'en';
    }
  }

  void setLocale(Locale locale) {
    state = locale;
    LanguageService.currentLocaleCode = locale.languageCode;
    HiveService.put(AppConstants.authBox, 'language_key', locale.languageCode);
  }

  void toggleLocale() {
    if (state.languageCode == 'ar') {
      setLocale(const Locale('en'));
    } else {
      setLocale(const Locale('ar'));
    }
  }
}
