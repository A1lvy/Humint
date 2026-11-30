import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/settings/data/package_info_provider.dart';
import 'package:humint/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void mockPackageInfo({
    required String version,
    required String buildNumber,
  }) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppPackageInfoReader.channel, (call) async {
      if (call.method == 'getPackageInfo') {
        return <String, String>{
          'version': version,
          'buildNumber': buildNumber,
        };
      }
      return null;
    });
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockPackageInfo(version: '0.3.0', buildNumber: '3');
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AppPackageInfoReader.channel, null);
  });

  Widget createTestWidget() {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const SettingsScreen(),
      ),
    );
  }

  testWidgets('renders all settings sections and controls', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    // Verify Title
    expect(find.text('Pengaturan'), findsOneWidget);

    // Verify Sections
    expect(find.text('TAMPILAN & TEMA'), findsOneWidget);
    expect(find.text('AKADEMIK'), findsOneWidget);
    expect(find.text('DATA & CADANGAN'), findsOneWidget);
    expect(find.text('TENTANG HUMINT'), findsOneWidget);

    // Verify Theme buttons
    expect(find.text('Sistem'), findsOneWidget);
    expect(find.text('Terang'), findsOneWidget);
    expect(find.text('Gelap'), findsOneWidget);

    // Verify Reduce Glass switch
    expect(find.text('Kurangi efek kaca'), findsOneWidget);

    // Verify Academic tile
    expect(find.text('Kelola Mata Pelajaran'), findsOneWidget);

    // Verify Backup tile
    expect(find.text('Ekspor Cadangan (JSON)'), findsOneWidget);

    // Verify About Card displays dynamic version and build number
    expect(find.text('HUMINT'), findsOneWidget);
    expect(find.text('v0.3.0'), findsOneWidget);
    expect(find.text('Build 3'), findsOneWidget);
    expect(find.text('Lisensi Sumber Terbuka'), findsOneWidget);
  });

  testWidgets('displays dynamic package metadata in About and LicensePage',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    mockPackageInfo(version: '1.4.0', buildNumber: '9');

    await tester.pumpWidget(createTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('v1.4.0'), findsOneWidget);
    expect(find.text('Build 9'), findsOneWidget);

    await tester.ensureVisible(find.text('Lisensi Sumber Terbuka'));
    await tester.tap(find.text('Lisensi Sumber Terbuka'));
    await tester.pumpAndSettle();

    expect(find.text('1.4.0+9'), findsOneWidget);
  });

  testWidgets('tapping theme button switches selection', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createTestWidget());
    await tester.pump();

    // Tap 'Gelap'
    await tester.tap(find.text('Gelap'));
    await tester.pump();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('pref_theme_mode'), 'dark');
  });
}
