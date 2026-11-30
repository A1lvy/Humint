import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kThemeModeKey = 'pref_theme_mode';
const String kReduceGlassKey = 'pref_reduce_glass';

/// State representing user settings.
@immutable
class SettingsState {
  const SettingsState({
    required this.themeMode,
    required this.reduceGlass,
  });

  final ThemeMode themeMode;
  final bool reduceGlass;

  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? reduceGlass,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      reduceGlass: reduceGlass ?? this.reduceGlass,
    );
  }

  static const initial = SettingsState(
    themeMode: ThemeMode.system,
    reduceGlass: false,
  );
}

/// Manages app settings state and persists to SharedPreferences.
class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(SettingsState.initial) {
    _loadFromPreferences();
  }

  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = prefs.getString(kThemeModeKey);
      final reduce = prefs.getBool(kReduceGlassKey) ?? false;

      final mode = switch (modeStr) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

      state = SettingsState(
        themeMode: mode,
        reduceGlass: reduce,
      );
    } catch (_) {
      // Fallback to default initial state
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await prefs.setString(kThemeModeKey, modeStr);
    } catch (_) {}
  }

  Future<void> setReduceGlass(bool value) async {
    state = state.copyWith(reduceGlass: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kReduceGlassKey, value);
    } catch (_) {}
  }
}

/// Provider for app settings.
final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});
