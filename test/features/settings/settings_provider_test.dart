import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/features/settings/data/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SettingsNotifier Tests', () {
    test('initial state defaults to system theme and reduceGlass false', () {
      final notifier = SettingsNotifier();
      expect(notifier.state.themeMode, ThemeMode.system);
      expect(notifier.state.reduceGlass, isFalse);
    });

    test('updates theme mode and persists to SharedPreferences', () async {
      final notifier = SettingsNotifier();
      await notifier.setThemeMode(ThemeMode.dark);
      expect(notifier.state.themeMode, ThemeMode.dark);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kThemeModeKey), 'dark');
    });

    test('toggles reduce glass and persists to SharedPreferences', () async {
      final notifier = SettingsNotifier();
      await notifier.setReduceGlass(true);
      expect(notifier.state.reduceGlass, isTrue);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kReduceGlassKey), isTrue);
    });

    test('persists reminder and focus notification settings', () async {
      final notifier = SettingsNotifier();
      expect(notifier.state.remindersEnabled, isTrue);
      expect(notifier.state.defaultReminderOffsetMinutes, isNull);
      expect(notifier.state.focusNotificationsEnabled, isTrue);
      expect(notifier.state.focusPreStartMinutes, 5);

      await notifier.setRemindersEnabled(false);
      await notifier.setDefaultReminderOffset(180);
      await notifier.setFocusNotificationsEnabled(false);
      await notifier.setFocusPreStartMinutes(15);

      expect(notifier.state.remindersEnabled, isFalse);
      expect(notifier.state.defaultReminderOffsetMinutes, 180);
      expect(notifier.state.focusNotificationsEnabled, isFalse);
      expect(notifier.state.focusPreStartMinutes, 15);

      await notifier.setDefaultReminderOffset(null);
      expect(notifier.state.defaultReminderOffsetMinutes, isNull);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kRemindersEnabledKey), isFalse);
      expect(prefs.getInt(kDefaultReminderOffsetKey), -1);
      expect(prefs.getBool(kFocusNotificationsEnabledKey), isFalse);
      expect(prefs.getInt(kFocusPreStartMinutesKey), 15);
    });
  });
}
