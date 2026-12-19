import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spoonful/data/repositories/settings_repository.dart';
import 'package:spoonful/presentation/state/settings_providers.dart';

/// State notifier provider for ThemeMode
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  return ThemeModeNotifier(settingsRepo);
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final SettingsRepository _settingsRepo;
  StreamSubscription? _sub;

  ThemeModeNotifier(this._settingsRepo) : super(ThemeMode.system) {
    _init();
  }

  void _init() {
    _sub = _settingsRepo.watchSettings().listen((settings) {
      final mode = _parseThemeMode(settings.themeMode);
      if (state != mode) {
        state = mode;
      }
    });
  }

  static ThemeMode _parseThemeMode(String modeStr) {
    switch (modeStr) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  static String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _settingsRepo.updateThemeMode(_themeModeToString(mode));
  }

  Future<void> toggleTheme({Brightness? currentBrightness}) async {
    final bool currentlyDark;
    if (currentBrightness != null) {
      currentlyDark = currentBrightness == Brightness.dark;
    } else if (state == ThemeMode.system) {
      currentlyDark =
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark;
    } else {
      currentlyDark = state == ThemeMode.dark;
    }
    final next = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    await setThemeMode(next);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
