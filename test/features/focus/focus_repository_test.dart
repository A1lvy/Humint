import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/database/app_database.dart';
import 'package:humint/features/focus/data/local_focus_repository.dart';
import 'package:humint/features/focus/domain/focus_app_rule.dart';
import 'package:humint/features/focus/domain/focus_session.dart';

void main() {
  late AppDatabase db;
  late LocalFocusRepository repo;

  setUp(() {
    db = AppDatabase.forTestingExecutor(NativeDatabase.memory());
    repo = LocalFocusRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('LocalFocusRepository & Drift v2 Schema', () {
    test('schemaVersion is 2 and creates focus tables cleanly', () async {
      expect(db.schemaVersion, 2);
      expect(await repo.getSchedules(), isEmpty);
      expect(await repo.getAppRules(), isEmpty);
      expect(await repo.getActiveSession(), isNull);
    });

    test('supports full schedule CRUD, toggle, softDelete, and restore',
        () async {
      final created = await repo.createSchedule(
        name: 'Belajar Malam',
        daysOfWeek: const {1, 2, 3},
        startMinutes: 19 * 60,
        endMinutes: 21 * 60,
        blockedPackages: const ['com.instagram.android'],
        allowedPackages: const ['com.whatsapp'],
      );

      expect(created.name, 'Belajar Malam');
      expect(created.daysOfWeek, {1, 2, 3});
      expect(created.blockedPackages, ['com.instagram.android']);
      expect(created.allowedPackages, ['com.whatsapp']);

      await repo.setScheduleEnabled(created.id, false);
      final toggled = await repo.getScheduleById(created.id);
      expect(toggled?.isEnabled, isFalse);

      final updated = await repo.updateSchedule(
        toggled!.copyWith(name: 'Persiapan Ujian', isEnabled: true),
      );
      expect(updated.name, 'Persiapan Ujian');

      await repo.softDeleteSchedule(created.id);
      expect(await repo.getSchedules(), isEmpty);

      await repo.restoreSchedule(created.id);
      final restoredList = await repo.getSchedules();
      expect(restoredList.length, 1);
      expect(restoredList.first.name, 'Persiapan Ujian');
    });

    test('supports upserting, switching, and deleting app rules', () async {
      await repo.upsertAppRule(
        packageId: 'com.zhiliaoapp.musically',
        appName: 'TikTok',
        ruleType: FocusAppRuleType.blocked,
      );
      var rules = await repo.getAppRules();
      expect(rules.length, 1);
      expect(rules.first.isBlocked, isTrue);

      // Switching same packageId to allowedException replaces rule cleanly
      await repo.upsertAppRule(
        packageId: 'com.zhiliaoapp.musically',
        appName: 'TikTok',
        ruleType: FocusAppRuleType.allowedException,
      );
      rules = await repo.getAppRules();
      expect(rules.length, 1);
      expect(rules.first.isAllowedException, isTrue);

      await repo.deleteAppRule('com.zhiliaoapp.musically');
      expect(await repo.getAppRules(), isEmpty);
    });

    test('manages active session lifecycle and blocked attempt counts',
        () async {
      final now = DateTime.now().toUtc();
      final session = await repo.startSession(
        label: 'Fokus 25 Menit',
        startedAt: now,
        plannedEndAt: now.add(const Duration(minutes: 25)),
        wasAutomatic: false,
      );

      expect(session.isActive, isTrue);
      final active = await repo.getActiveSession();
      expect(active?.id, session.id);

      await repo.updateBlockedAttempts(session.id, 3);
      final ended = await repo.endSession(
        session.id,
        status: FocusSessionStatus.completed,
        blockedAttemptsCount: 4,
      );

      expect(ended?.status, FocusSessionStatus.completed);
      expect(ended?.blockedAttemptsCount, 4);
      expect(await repo.getActiveSession(), isNull);
    });
  });
}
