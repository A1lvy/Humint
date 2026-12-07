import 'package:flutter_test/flutter_test.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_policy.dart';
import 'package:humint/features/focus/domain/focus_schedule.dart';

void main() {
  group('FocusSchedule', () {
    final baseTime = DateTime.utc(2026, 12, 7, 10, 0);

    FocusSchedule makeSchedule({
      Set<int> daysOfWeek = const {1, 2, 3, 4, 5},
      int startMinutes = 19 * 60,
      int endMinutes = 21 * 60,
      bool isEnabled = true,
      List<String> blockedPackages = const [],
      List<String> allowedPackages = const [],
    }) {
      return FocusSchedule(
        id: 'sched-1',
        name: 'Belajar Malam',
        daysOfWeek: daysOfWeek,
        startMinutes: startMinutes,
        endMinutes: endMinutes,
        isEnabled: isEnabled,
        blockedPackages: blockedPackages,
        allowedPackages: allowedPackages,
        createdAt: baseTime,
        updatedAt: baseTime,
      );
    }

    test('encodeDaysMask and decodeDaysMask round-trip accurately', () {
      const days = {1, 3, 5, 7};
      final mask = FocusSchedule.encodeDaysMask(days);
      expect(FocusSchedule.decodeDaysMask(mask), days);
      expect(FocusSchedule.formatDaysSummary({1, 2, 3, 4, 5}), 'Sen – Jum');
      expect(FocusSchedule.formatDaysSummary({1, 2, 3, 4, 5, 6, 7}), 'Setiap hari');
      expect(FocusSchedule.formatDaysSummary({6, 7}), 'Akhir pekan');
    });

    test('same-day isActiveAt and currentWindowEnd behave accurately', () {
      final schedule = makeSchedule(); // Mon-Fri 19:00 - 21:00

      // Monday 2026-12-07 at 19:30 local -> active
      final activeNow = DateTime(2026, 12, 7, 19, 30);
      expect(schedule.isActiveAt(activeNow), isTrue);
      expect(schedule.currentWindowEnd(activeNow), DateTime(2026, 12, 7, 21, 0));

      // Monday at 18:59 -> inactive
      expect(schedule.isActiveAt(DateTime(2026, 12, 7, 18, 59)), isFalse);
      // Monday at 21:00 (end boundary) -> inactive
      expect(schedule.isActiveAt(DateTime(2026, 12, 7, 21, 0)), isFalse);
      // Saturday at 19:30 -> inactive
      expect(schedule.isActiveAt(DateTime(2026, 12, 12, 19, 30)), isFalse);
    });

    test('overnight schedule spans across midnight cleanly', () {
      // Friday only: 22:00 -> 05:00
      final schedule = makeSchedule(
        daysOfWeek: const {5},
        startMinutes: 22 * 60,
        endMinutes: 5 * 60,
      );

      expect(schedule.isOvernight, isTrue);
      // Friday 23:15 -> active, ends Saturday 05:00
      final fridayLate = DateTime(2026, 12, 11, 23, 15);
      expect(schedule.isActiveAt(fridayLate), isTrue);
      expect(
        schedule.currentWindowEnd(fridayLate),
        DateTime(2026, 12, 12, 5, 0),
      );

      // Saturday 04:30 -> still active from Friday window, ends Saturday 05:00
      final saturdayEarly = DateTime(2026, 12, 12, 4, 30);
      expect(schedule.isActiveAt(saturdayEarly), isTrue);
      expect(
        schedule.currentWindowEnd(saturdayEarly),
        DateTime(2026, 12, 12, 5, 0),
      );

      // Saturday 05:00 -> ended
      expect(schedule.isActiveAt(DateTime(2026, 12, 12, 5, 0)), isFalse);
    });

    test('nextStartAfter returns next upcoming scheduled start', () {
      final schedule = makeSchedule(
        daysOfWeek: const {1, 3}, // Mon, Wed
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
      );

      // Monday 20:00 -> next is Wednesday 19:00
      final monEvening = DateTime(2026, 12, 7, 20, 0);
      expect(schedule.nextStartAfter(monEvening), DateTime(2026, 12, 9, 19, 0));

      // Disabled schedule returns null
      expect(
        schedule.copyWith(isEnabled: false).nextStartAfter(monEvening),
        isNull,
      );
    });
  });

  group('FocusBlockPolicy', () {
    test('always protects Humint, phone/dialer, and launchers', () {
      expect(FocusBlockPolicy.isSystemSafePackage('com.humint.app'), isTrue);
      expect(
        FocusBlockPolicy.isSystemSafePackage('com.google.android.dialer'),
        isTrue,
      );
      expect(
        FocusBlockPolicy.isSystemSafePackage('com.android.emergency'),
        isTrue,
      );
      expect(
        FocusBlockPolicy.isSystemSafePackage('com.sec.android.app.launcher'),
        isTrue,
      );
      expect(
        FocusBlockPolicy.isSystemSafePackage('com.instagram.android'),
        isFalse,
      );
    });

    test('allowed exceptions override blocked packages at global and schedule level',
        () {
      final now = DateTime.utc(2026, 12, 7);
      final globalRules = [
        FocusAppRule(
          packageId: 'com.instagram.android',
          appName: 'Instagram',
          ruleType: FocusAppRuleType.blocked,
          updatedAt: now,
        ),
        FocusAppRule(
          packageId: 'com.whatsapp',
          appName: 'WhatsApp',
          ruleType: FocusAppRuleType.blocked,
          updatedAt: now,
        ),
        FocusAppRule(
          packageId: 'com.whatsapp',
          appName: 'WhatsApp',
          ruleType: FocusAppRuleType.allowedException,
          updatedAt: now,
        ),
        FocusAppRule(
          packageId: 'com.humint.app',
          appName: 'Humint',
          ruleType: FocusAppRuleType.blocked,
          updatedAt: now,
        ),
      ];

      final schedule = FocusSchedule(
        id: 's1',
        name: 'Belajar',
        daysOfWeek: const {1},
        startMinutes: 600,
        endMinutes: 700,
        isEnabled: true,
        blockedPackages: const ['com.zhiliaoapp.musically'],
        allowedPackages: const ['com.instagram.android'],
        createdAt: now,
        updatedAt: now,
      );

      final blocked = FocusBlockPolicy.effectiveBlockedPackages(
        schedule: schedule,
        globalRules: globalRules,
      );

      // TikTok remains blocked; WhatsApp (global exception), Instagram (schedule
      // exception), and Humint (system-safe) are never blocked.
      expect(blocked, {'com.zhiliaoapp.musically'});
      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.zhiliaoapp.musically',
          schedule: schedule,
          globalRules: globalRules,
        ),
        isTrue,
      );
      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.instagram.android',
          schedule: schedule,
          globalRules: globalRules,
        ),
        isFalse,
      );
      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.humint.app',
          schedule: schedule,
          globalRules: globalRules,
        ),
        isFalse,
      );
      // Regional TikTok SEA/ID package matches TikTok rule and MIUI launcher stays safe.
      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.ss.android.ugc.trill',
          schedule: schedule,
          globalRules: globalRules,
        ),
        isTrue,
      );
      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.miui.home',
          schedule: schedule,
          globalRules: globalRules,
        ),
        isFalse,
      );
    });

    test('blocks Snapchat case-insensitively and honors regional allowed exception', () {
      final now = DateTime.utc(2026, 6, 1);
      final rules = [
        FocusAppRule(
          packageId: ' com.snapchat.android ',
          appName: 'Snapchat',
          ruleType: FocusAppRuleType.blocked,
          updatedAt: now,
        ),
        FocusAppRule(
          packageId: 'com.ss.android.ugc.trill',
          appName: 'TikTok',
          ruleType: FocusAppRuleType.blocked,
          updatedAt: now,
        ),
        FocusAppRule(
          packageId: 'com.zhiliaoapp.musically',
          appName: 'TikTok',
          ruleType: FocusAppRuleType.allowedException,
          updatedAt: now,
        ),
      ];

      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.snapchat.android',
          globalRules: rules,
        ),
        isTrue,
      );
      expect(
        FocusBlockPolicy.shouldBlockPackage(
          'com.ss.android.ugc.trill',
          globalRules: rules,
        ),
        isFalse,
      );
    });
  });
}
