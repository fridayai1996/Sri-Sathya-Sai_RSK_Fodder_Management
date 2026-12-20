import 'package:flutter_test/flutter_test.dart';
import 'package:rsk_fmis_app/data/csv_service.dart';
import 'package:rsk_fmis_app/data/fmis_database.dart';
import 'package:rsk_fmis_app/data/password_hasher.dart';
import 'package:rsk_fmis_app/data/seed_data.dart';
import 'package:rsk_fmis_app/models/fodder_report.dart';
import 'package:rsk_fmis_app/models/summary.dart';
import 'package:rsk_fmis_app/models/village.dart';
import 'package:rsk_fmis_app/services/update_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('FodderReport calculations', () {
    test('separates dry and green gaps, expected production, seed & troughs', () {
      const r = FodderReport(
        clientUuid: 'u1',
        villageId: 1,
        period: '2026-12',
        cattle: 100,
        buffalo: 50,
        sheep: 200,
        goats: 80,
        dryAvailable: 80,
        dryRequired: 120,
        greenAvailable: 90,
        greenRequired: 60,
        indExpectedMt: 10,
        commExpectedMt: 5,
        tankProposedAcres: 4,
        tankSownAcres: 3,
        tankExpectedMt: 7.5,
        seedReceivedKg: 200,
        seedDistributedKg: 140,
        troughTotal: 10,
        troughWater: 6,
        troughRepair: 2,
        updatedAt: '2026-12-20T00:00:00Z',
      );

      expect(r.largeAnimals, 150);
      expect(r.smallRuminants, 280);
      expect(r.dryGap, -40);
      expect(r.dryDeficit, 40);
      expect(r.drySurplus, 0);
      expect(r.greenGap, 30);
      expect(r.greenDeficit, 0);
      expect(r.greenSurplus, 30);
      expect(r.expectedProductionMt, 22.5);
      expect(r.seedBalanceKg, 60);
      expect(r.troughsEmpty, 4);
      expect(r.waterFillPct, 60.0);
      expect(r.deficitFlag, 'DEFICIT');
      expect(r.isCritical, isFalse);
      expect(r.needsDataReview, isFalse);
    });

    test('triggers critical shortage (<50%) and REVIEW flags accurately', () {
      const r = FodderReport(
        clientUuid: 'u2',
        villageId: 2,
        period: '2026-12',
        dryAvailable: 49,
        dryRequired: 100,
        greenAvailable: 60,
        greenRequired: 60,
        tankProposedAcres: 2,
        tankSownAcres: 3,
        seedReceivedKg: 50,
        seedDistributedKg: 70,
        troughTotal: 5,
        troughWater: 6,
        troughRepair: 6,
        updatedAt: '2026-12-20T00:00:00Z',
      );

      expect(r.isCritical, isTrue);
      expect(r.needsDataReview, isTrue);
      expect(r.dataCheckFlag, 'REVIEW');
      expect(r.reviewIssues.length, 4);
    });
  });

  group('CsvService', () {
    test('exports 49 columns matching Excel FORM RESPONSES + audit fields', () {
      const r = FodderReport(
        clientUuid: 'u3',
        villageId: 1,
        period: '2026-12',
        mandal: 'Puttaparthi',
        rskCode: 'RSK-PTP-01',
        rskName: 'North RSK',
        gp: 'GP 1',
        village: 'Test, Village',
        remarks: 'Line 1\n"Quoted"',
        dryAvailable: 100,
        dryRequired: 120,
        waterShortage: true,
        updatedAt: '2026-12-20T00:00:00Z',
      );
      final csv = CsvService.exportReportsCsv([r]);
      final rows = CsvService.parseCsvRows(csv);
      expect(rows.length, 2);
      expect(rows.first.length, CsvService.reportHeaders.length);
      expect(rows[1][6], 'Test, Village');
      expect(rows[1][34], 'Yes');
      expect(rows[1][37], 'Line 1\n"Quoted"');
    });

    test('parses RSK MASTER CSV with header detection', () {
      const sample = '''
RSK code,RSK name,Mandal,Gram Panchayat,Village,Active (Y/N)
RSK-001,Sample One,Kadiri,GP A,Village A,Y
RSK-002,Sample Two,Hindupur,GP B,Village B,N
''';
      final villages = CsvService.parseRskMasterCsv(sample);
      expect(villages.length, 2);
      expect(villages[0].rskCode, 'RSK-001');
      expect(villages[0].active, isTrue);
      expect(villages[1].mandal, 'Hindupur');
      expect(villages[1].active, isFalse);
    });
  });

  group('FmisDatabase RBAC & workflow', () {
    late FmisDatabase fmis;

    setUp(() async {
      final raw = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: FmisDatabase.createSchema,
        ),
      );
      fmis = FmisDatabase();
      await fmis.openWith(raw);
    });

    tearDown(() async {
      await fmis.close();
    });

    test('seeds users, villages, reports and enforces role scopes', () async {
      final admin = await fmis.authenticate(SeedData.demoAdminUser, SeedData.demoAdminPass);
      final mandal = await fmis.authenticate(SeedData.demoMandalUser, SeedData.demoMandalPass);
      final field = await fmis.authenticate(SeedData.demoFieldUser, SeedData.demoFieldPass);

      expect(admin, isNotNull);
      expect(mandal, isNotNull);
      expect(field, isNotNull);
      expect(await fmis.authenticate('admin', 'wrong'), isNull);

      final adminV = await fmis.listVillagesForUser(admin!);
      final mandalV = await fmis.listVillagesForUser(mandal!);
      final fieldV = await fmis.listVillagesForUser(field!);

      expect(adminV.length, 10);
      expect(mandalV.every((v) => v.mandal == 'Puttaparthi'), isTrue);
      expect(fieldV.every((v) => v.rskCode == 'RSK-PTP-01'), isTrue);

      final adminReports = await fmis.listReports(user: admin, period: SeedData.currentPeriod());
      final stats = DashboardStats.compute(adminV, adminReports);
      expect(stats.assignedVillages, 10);
      expect(stats.submittedReports, 7); // 8 sample minus 1 draft
      expect(stats.draftReports, 1);
      expect(stats.pendingVillages, 3);
      expect(stats.criticalVillages, 2); // Kutagulla & Gotluru
      expect(stats.reviewFlags, 1); // Muthyalacheruvu

      // Field user cannot verify reports
      final submitted = adminReports.firstWhere((r) => r.status == ReportStatus.submitted);
      expect(
        () => fmis.verifyReport(submitted.id!, field),
        throwsStateError,
      );

      // Field user cannot overwrite a Verified report
      final verified = adminReports.firstWhere((r) => r.village == 'Puttaparthi Rural');
      expect(
        () => fmis.saveReport(verified, actor: field),
        throwsStateError,
      );

      // District Admin can bulk import RSK CSV rows
      await fmis.upsertVillagesBulk(const [
        Village(
          rskCode: 'RSK-NEW-01',
          rskName: 'New RSK',
          mandal: 'Somandepalli',
          gp: 'Somandepalli GP',
          village: 'Somandepalli',
        ),
      ]);
      expect((await fmis.listVillagesForUser(admin)).length, 11);
    });

    test('PasswordHasher generates unique salts and verifies accurately', () {
      final s1 = PasswordHasher.generateSalt();
      final s2 = PasswordHasher.generateSalt();
      expect(s1, isNot(equals(s2)));
      final h = PasswordHasher.hash('SecretPass123!', s1);
      expect(PasswordHasher.verify('SecretPass123!', s1, h), isTrue);
      expect(PasswordHasher.verify('WrongPass!', s1, h), isFalse);
    });
  });

  group('UpdateService semver comparison', () {
    test('detects newer versions including pilot suffixes', () {
      expect(UpdateService.isNewer('1.1.0', '1.2.0'), isTrue);
      expect(UpdateService.isNewer('1.1.0', 'v1.2.0-pilot'), isTrue);
      expect(UpdateService.isNewer('1.2.0', '2.0.0'), isTrue);
      expect(UpdateService.isNewer('1.2.0', '1.2.1'), isTrue);
      expect(UpdateService.isNewer('1.2.0', '1.2.0'), isFalse);
      expect(UpdateService.isNewer('1.2.0', 'v1.1.9-pilot'), isFalse);
    });
  });
}
