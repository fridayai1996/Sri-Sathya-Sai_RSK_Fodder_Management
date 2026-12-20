import 'package:flutter_test/flutter_test.dart';
import 'package:rsk_fmis_app/data/app_state.dart';
import 'package:rsk_fmis_app/data/fmis_database.dart';
import 'package:rsk_fmis_app/data/seed_data.dart';
import 'package:rsk_fmis_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('Renders branded login, toggles EN/Telugu, signs in to Dashboard', (tester) async {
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

    expect(find.text('SSS RSK FMIS'), findsOneWidget);
    expect(find.text('District Admin'), findsOneWidget);
    expect(find.text('Mandal Verifier'), findsOneWidget);
    expect(find.text('Field / RSK'), findsOneWidget);

    await tester.tap(find.text('తెలుగు'));
    await tester.pumpAndSettle();
    expect(find.text('శ్రీ సత్యసాయి RSK పశుగ్రాసం'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('SSS RSK FMIS'), findsOneWidget);

    // Sign in as District Admin inside runAsync for real sqlite_ffi I/O
    await tester.runAsync(() async {
      final ok = await state.login(SeedData.demoAdminUser, SeedData.demoAdminPass);
      expect(ok, isTrue);
    });
    await tester.pumpAndSettle();

    expect(find.text('7/10'), findsOneWidget); // 7 submitted/verified/revision out of 10
    expect(find.text('Dry Fodder (30-day)'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Green Fodder (30-day)'), 200);
    expect(find.text('Green Fodder (30-day)'), findsOneWidget);

    await tester.runAsync(() => db.close());
  });
}
