import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String kThemeModeKey = 'pref_theme_mode';
const String kReduceGlassKey = 'pref_reduce_glass';
const String kRemindersEnabledKey = 'pref_reminders_enabled';
const String kDefaultReminderOffsetKey = 'pref_default_reminder_offset';
const String kFocusNotificationsEnabledKey = 'pref_focus_notifications_enabled';
const String kFocusPreStartMinutesKey = 'pref_focus_pre_start_minutes';

/// State representing user settings.
@immutable
class SettingsState {
  const SettingsState({
    required this.themeMode,
    required this.reduceGlass,
    this.remindersEnabled = true,
    this.defaultReminderOffsetMinutes,
    this.focusNotificationsEnabled = true,
    this.focusPreStartMinutes = 5,
  });

  final ThemeMode themeMode;
  final bool reduceGlass;
  final bool remindersEnabled;
  final int? defaultReminderOffsetMinutes;
  final bool focusNotificationsEnabled;
  final int focusPreStartMinutes;

  SettingsState copyWith({
    ThemeMode? themeMode,
    bool? reduceGlass,
    bool? remindersEnabled,
    int? defaultReminderOffsetMinutes,
    bool clearDefaultReminderOffset = false,
    bool? focusNotificationsEnabled,
    int? focusPreStartMinutes,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      reduceGlass: reduceGlass ?? this.reduceGlass,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      defaultReminderOffsetMinutes: clearDefaultReminderOffset
          ? null
          : (defaultReminderOffsetMinutes ?? this.defaultReminderOffsetMinutes),
      focusNotificationsEnabled:
          focusNotificationsEnabled ?? this.focusNotificationsEnabled,
      focusPreStartMinutes: focusPreStartMinutes ?? this.focusPreStartMinutes,
    );
  }

  static const initial = SettingsState(
    themeMode: ThemeMode.system,
    reduceGlass: false,
    remindersEnabled: true,
    defaultReminderOffsetMinutes: null,
    focusNotificationsEnabled: true,
    focusPreStartMinutes: 5,
  );
}

/// Manages app settings state and persists to SharedPreferences.
class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(SettingsState.initial) {
    _loadFromPreferences();
  }

  final Completer<void> _loadCompleter = Completer<void>();
  final Set<String> _dirtyKeys = {};

  /// Completes once persisted preferences have been loaded (or fallback applied).
  Future<void> get initialized => _loadCompleter.future;

  bool get isLoaded => _loadCompleter.isCompleted;

  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final modeStr = prefs.getString(kThemeModeKey);
      final reduce = prefs.getBool(kReduceGlassKey) ?? false;
      final remindersEnabled = prefs.getBool(kRemindersEnabledKey) ?? true;
      final defaultOffsetRaw = prefs.getInt(kDefaultReminderOffsetKey);
      final defaultOffset =
          (defaultOffsetRaw != null && defaultOffsetRaw >= 0)
              ? defaultOffsetRaw
              : null;
      final focusNotificationsEnabled =
          prefs.getBool(kFocusNotificationsEnabledKey) ?? true;
      final focusPreStartMinutes =
          prefs.getInt(kFocusPreStartMinutesKey) ?? 5;

      final mode = switch (modeStr) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

      if (!mounted) return;
      state = SettingsState(
        themeMode: _dirtyKeys.contains(kThemeModeKey) ? state.themeMode : mode,
        reduceGlass:
            _dirtyKeys.contains(kReduceGlassKey) ? state.reduceGlass : reduce,
        remindersEnabled: _dirtyKeys.contains(kRemindersEnabledKey)
            ? state.remindersEnabled
            : remindersEnabled,
        defaultReminderOffsetMinutes:
            _dirtyKeys.contains(kDefaultReminderOffsetKey)
                ? state.defaultReminderOffsetMinutes
                : defaultOffset,
        focusNotificationsEnabled:
            _dirtyKeys.contains(kFocusNotificationsEnabledKey)
                ? state.focusNotificationsEnabled
                : focusNotificationsEnabled,
        focusPreStartMinutes: _dirtyKeys.contains(kFocusPreStartMinutesKey)
            ? state.focusPreStartMinutes
            : focusPreStartMinutes,
      );
    } catch (_) {
      // Fallback to default initial state
    } finally {
      if (!_loadCompleter.isCompleted) {
        _loadCompleter.complete();
      }
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _dirtyKeys.add(kThemeModeKey);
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
    _dirtyKeys.add(kReduceGlassKey);
    state = state.copyWith(reduceGlass: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kReduceGlassKey, value);
    } catch (_) {}
  }

  Future<void> setRemindersEnabled(bool value) async {
    _dirtyKeys.add(kRemindersEnabledKey);
    state = state.copyWith(remindersEnabled: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kRemindersEnabledKey, value);
    } catch (_) {}
  }

  Future<void> setDefaultReminderOffset(int? minutes) async {
    _dirtyKeys.add(kDefaultReminderOffsetKey);
    state = minutes == null
        ? state.copyWith(clearDefaultReminderOffset: true)
        : state.copyWith(defaultReminderOffsetMinutes: minutes);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(kDefaultReminderOffsetKey, minutes ?? -1);
    } catch (_) {}
  }

  Future<void> setFocusNotificationsEnabled(bool value) async {
    _dirtyKeys.add(kFocusNotificationsEnabledKey);
    state = state.copyWith(focusNotificationsEnabled: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kFocusNotificationsEnabledKey, value);
    } catch (_) {}
  }

  Future<void> setFocusPreStartMinutes(int minutes) async {
    _dirtyKeys.add(kFocusPreStartMinutesKey);
    state = state.copyWith(focusPreStartMinutes: minutes);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(kFocusPreStartMinutesKey, minutes);
    } catch (_) {}
  }
}

/// Provider for app settings.
final settingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});
