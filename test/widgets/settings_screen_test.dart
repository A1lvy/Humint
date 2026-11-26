import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:humint/core/theme/app_theme.dart';
import 'package:humint/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
    await tester.pump();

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

    // Verify About Card
    expect(find.text('HUMINT'), findsOneWidget);
    expect(find.text('v0.1.0+1'), findsOneWidget);
    expect(find.text('Lisensi Sumber Terbuka'), findsOneWidget);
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
