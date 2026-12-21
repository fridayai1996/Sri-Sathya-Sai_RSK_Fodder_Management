import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rsk_fmis_app/data/app_state.dart';
import 'package:rsk_fmis_app/data/fmis_database.dart';
import 'package:rsk_fmis_app/data/seed_data.dart';
import 'package:rsk_fmis_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Redesigned login, bilingual toggle, dashboard, reports & form render cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});

    late FmisDatabase db;
    late AppState state;

    await tester.runAsync(() async {
      final raw = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: FmisDatabase.createSchema,
        ),
      );
      db = FmisDatabase();
      await db.openWith(raw);
      state = AppState(db);
      await state.init();
    });

    await tester.pumpWidget(RskFmisApp(state: state));
    await tester.pumpAndSettle();

    // Branded login checks
    expect(find.text('District Admin'), findsOneWidget);
    expect(find.text('Government of Andhra Pradesh'), findsOneWidget);

    // Toggle Telugu & back
    await tester.tap(find.text('తెలుగు'));
    await tester.pumpAndSettle();
    expect(find.text('సైన్ ఇన్'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);

    // Sign in as District Admin
    await tester.runAsync(() async {
      final ok = await state.login(SeedData.demoAdminUser, SeedData.demoAdminPass);
      expect(ok, isTrue);
    });
    await tester.pumpAndSettle();

    // Dashboard checks (reference-style status snapshots + quick actions)
    expect(find.text('ADEQUATE'), findsWidgets);
    expect(find.text('DEFICIT'), findsWidgets);
    expect(find.text('CRITICAL'), findsWidgets);
    expect(find.text('All reports'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Dry fodder (30-day)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Dry fodder (30-day)'), findsOneWidget);

    // Navigate to Reports tab and verify workflow stepper renders
    await tester.tap(find.text('Reports'));
    await tester.pumpAndSettle();
    expect(find.text('Pending (3)'), findsOneWidget);

    // Navigate to More / Admin tab and verify Cloud Sync & Auto-Update sections render
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sync with cloud'), findsWidgets);

    // Navigate to Home, scroll back up, and verify quick-action New Report flow opens form cleanly
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    final newReportBtn = find.text('New report');
    expect(newReportBtn, findsWidgets);
    await tester.ensureVisible(newReportBtn.first);
    await tester.pumpAndSettle();
    await tester.tap(newReportBtn.first);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final backBtn = find.byTooltip('Back');
    if (backBtn.evaluate().isNotEmpty) {
      await tester.tap(backBtn.first);
      await tester.pumpAndSettle();
    }

    // Narrow 320px + 1.35x text scale stress check on Dashboard
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.runAsync(() => db.close());
  });
}
