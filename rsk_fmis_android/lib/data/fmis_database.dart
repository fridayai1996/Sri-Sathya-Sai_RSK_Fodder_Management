import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/fodder_report.dart';
import '../models/user.dart';
import '../models/village.dart';
import 'password_hasher.dart';
import 'seed_data.dart';

class FmisDatabase {
  static const _dbName = 'sss_rsk_fmis.db';
  static const _dbVersion = 1;

  Database? _db;

  /// Optional override used by desktop unit tests with `sqflite_common_ffi`.
  Future<void> openWith(Database db) async {
    _db = db;
    await _ensureSeeded(db);
  }

  Future<Database> get db async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    final fullPath = p.join(dir, _dbName);
    _db = await openDatabase(
      fullPath,
      version: _dbVersion,
      onCreate: createSchema,
    );
    await _ensureSeeded(_db!);
    return _db!;
  }

  static Future<void> createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT UNIQUE NOT NULL,
        display_name TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        role TEXT NOT NULL,
        mandal TEXT NOT NULL DEFAULT '',
        rsk_code TEXT NOT NULL DEFAULT '',
        active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE villages(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        rsk_code TEXT NOT NULL,
        rsk_name TEXT NOT NULL,
        mandal TEXT NOT NULL,
        gp TEXT NOT NULL,
        village TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        UNIQUE(rsk_code, gp, village)
      )
    ''');

    await db.execute('''
      CREATE TABLE reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        client_uuid TEXT UNIQUE NOT NULL,
        village_id INTEGER NOT NULL,
        period TEXT NOT NULL,
        vaa_name TEXT NOT NULL DEFAULT '',
        vaha_name TEXT NOT NULL DEFAULT '',
        cattle INTEGER NOT NULL DEFAULT 0,
        buffalo INTEGER NOT NULL DEFAULT 0,
        sheep INTEGER NOT NULL DEFAULT 0,
        goats INTEGER NOT NULL DEFAULT 0,
        dry_available REAL NOT NULL DEFAULT 0,
        green_available REAL NOT NULL DEFAULT 0,
        dry_required REAL NOT NULL DEFAULT 0,
        green_required REAL NOT NULL DEFAULT 0,
        ind_farmers INTEGER NOT NULL DEFAULT 0,
        ind_acres REAL NOT NULL DEFAULT 0,
        ind_expected_mt REAL NOT NULL DEFAULT 0,
        comm_acres REAL NOT NULL DEFAULT 0,
        comm_expected_mt REAL NOT NULL DEFAULT 0,
        tank_proposed_acres REAL NOT NULL DEFAULT 0,
        tank_sown_acres REAL NOT NULL DEFAULT 0,
        tank_expected_mt REAL NOT NULL DEFAULT 0,
        seed_variety TEXT NOT NULL DEFAULT '',
        seed_received_kg REAL NOT NULL DEFAULT 0,
        seed_distributed_kg REAL NOT NULL DEFAULT 0,
        seed_additional_kg REAL NOT NULL DEFAULT 0,
        farmers_given_seed INTEGER NOT NULL DEFAULT 0,
        trough_total INTEGER NOT NULL DEFAULT 0,
        trough_water INTEGER NOT NULL DEFAULT 0,
        trough_repair INTEGER NOT NULL DEFAULT 0,
        trough_additional INTEGER NOT NULL DEFAULT 0,
        water_shortage INTEGER NOT NULL DEFAULT 0,
        drought_measures TEXT NOT NULL DEFAULT '',
        immediate_fodder_needed_mt REAL NOT NULL DEFAULT 0,
        remarks TEXT NOT NULL DEFAULT '',
        status TEXT NOT NULL DEFAULT 'Submitted',
        sync_status TEXT NOT NULL DEFAULT 'local_only',
        review_note TEXT NOT NULL DEFAULT '',
        created_by INTEGER,
        verified_by TEXT,
        verified_at TEXT,
        updated_at TEXT NOT NULL,
        UNIQUE(village_id, period),
        FOREIGN KEY(village_id) REFERENCES villages(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE audit_log(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        report_id INTEGER,
        actor TEXT NOT NULL,
        action TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _ensureSeeded(Database d) async {
    final userCount =
        Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM users')) ?? 0;
    if (userCount == 0) {
      for (final u in SeedData.users()) {
        await d.insert('users', u.toMap());
      }
    }

    final villageCount =
        Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM villages')) ??
            0;
    if (villageCount == 0) {
      final inserted = <Village>[];
      for (final v in SeedData.villages) {
        final id = await d.insert('villages', v.toMap());
        inserted.add(v.copyWith(id: id));
      }
      final period = SeedData.currentPeriod();
      for (final r in SeedData.sampleReports(inserted, period)) {
        await d.insert('reports', r.toDbMap());
      }
    }
  }

  // ---- Auth ----

  Future<FmisUser?> authenticate(String username, String password) async {
    final d = await db;
    final rows = await d.query(
      'users',
      where: 'username = ? AND active = 1',
      whereArgs: [username.trim()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final user = FmisUser.fromMap(rows.first);
    if (!PasswordHasher.verify(password, user.passwordSalt, user.passwordHash)) {
      return null;
    }
    return user;
  }

  Future<FmisUser?> getUserById(int id) async {
    final d = await db;
    final rows = await d.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : FmisUser.fromMap(rows.first);
  }

  /// Inserts or refreshes a cloud-authenticated user (including Google Sign-In)
  /// into local SQLite so the user continues working offline seamlessly.
  Future<FmisUser> upsertCloudUser({
    required String username,
    required String displayName,
    required UserRole role,
    String mandal = '',
    String rskCode = '',
  }) async {
    final d = await db;
    final existing = await d.query(
      'users',
      where: 'username = ?',
      whereArgs: [username],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await d.update(
        'users',
        {
          'display_name': displayName,
          'role': role.code,
          'mandal': mandal,
          'rsk_code': rskCode,
          'active': 1,
        },
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
      return (await getUserById(existing.first['id'] as int))!;
    }
    final id = await d.insert('users', {
      'username': username,
      'display_name': displayName,
      'password_hash': '',
      'password_salt': '',
      'role': role.code,
      'mandal': mandal,
      'rsk_code': rskCode,
      'active': 1,
    });
    return (await getUserById(id))!;
  }

  Future<List<FmisUser>> listUsers() async {
    final d = await db;
    final rows = await d.query('users', orderBy: 'role, username');
    return rows.map(FmisUser.fromMap).toList();
  }

  Future<void> createUser({
    required String username,
    required String displayName,
    required String password,
    required UserRole role,
    String mandal = '',
    String rskCode = '',
  }) async {
    final trimmedUser = username.trim();
    if (trimmedUser.isEmpty) throw ArgumentError('Username is required');
    if (password.length < 12) {
      throw ArgumentError('Password must have at least 12 characters');
    }
    if (role == UserRole.mandal && mandal.trim().isEmpty) {
      throw ArgumentError('Mandal is required for Mandal verifier');
    }
    if (role == UserRole.field && rskCode.trim().isEmpty) {
      throw ArgumentError('RSK code is required for Field user');
    }
    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hash(password, salt);
    final d = await db;
    await d.insert('users', {
      'username': trimmedUser,
      'display_name': displayName.trim().isEmpty ? trimmedUser : displayName.trim(),
      'password_hash': hash,
      'password_salt': salt,
      'role': role.code,
      'mandal': mandal.trim(),
      'rsk_code': rskCode.trim(),
      'active': 1,
    });
  }

  // ---- Villages ----

  Future<List<Village>> listVillagesForUser(FmisUser user) async {
    final d = await db;
    List<Map<String, Object?>> rows;
    if (user.isAdmin) {
      rows = await d.query('villages', orderBy: 'mandal, rsk_code, gp, village');
    } else if (user.isMandal) {
      rows = await d.query(
        'villages',
        where: 'mandal = ?',
        whereArgs: [user.mandal],
        orderBy: 'rsk_code, gp, village',
      );
    } else {
      rows = await d.query(
        'villages',
        where: 'rsk_code = ?',
        whereArgs: [user.rskCode],
        orderBy: 'gp, village',
      );
    }
    return rows.map(Village.fromMap).toList();
  }

  Future<int> addVillage(Village v) async {
    final d = await db;
    return d.insert('villages', v.toMap());
  }

  Future<void> setVillageActive(int id, bool active) async {
    final d = await db;
    await d.update(
      'villages',
      {'active': active ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> upsertVillagesBulk(List<Village> items) async {
    final d = await db;
    var count = 0;
    await d.transaction((txn) async {
      for (final v in items) {
        await txn.insert(
          'villages',
          v.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        count++;
      }
    });
    return count;
  }

  // ---- Reports ----

  Future<List<FodderReport>> listReports({
    required FmisUser user,
    String? period,
  }) async {
    final d = await db;
    final whereParts = <String>[];
    final args = <Object?>[];

    if (period != null && period.isNotEmpty) {
      whereParts.add('r.period = ?');
      args.add(period);
    }
    if (user.isMandal) {
      whereParts.add('v.mandal = ?');
      args.add(user.mandal);
    } else if (user.isField) {
      whereParts.add('v.rsk_code = ?');
      args.add(user.rskCode);
    }

    final whereClause = whereParts.isEmpty ? '' : 'WHERE ${whereParts.join(' AND ')}';
    final rows = await d.rawQuery('''
      SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
      FROM reports r
      JOIN villages v ON v.id = r.village_id
      $whereClause
      ORDER BY v.mandal, v.rsk_code, v.village, r.period DESC
    ''', args);
    return rows.map(FodderReport.fromMap).toList();
  }

  Future<FodderReport?> getReportForVillagePeriod(
    int villageId,
    String period,
  ) async {
    final d = await db;
    final rows = await d.rawQuery('''
      SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
      FROM reports r
      JOIN villages v ON v.id = r.village_id
      WHERE r.village_id = ? AND r.period = ?
      LIMIT 1
    ''', [villageId, period]);
    return rows.isEmpty ? null : FodderReport.fromMap(rows.first);
  }

  Future<int> saveReport(FodderReport report, {required FmisUser actor}) async {
    final d = await db;
    final existing = await getReportForVillagePeriod(report.villageId, report.period);
    if (existing != null && existing.isVerified && actor.isField) {
      throw StateError('Verified reports cannot be modified by Field users.');
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final data = report.toDbMap();
    data['updated_at'] = now;
    data['sync_status'] = 'pending_sync';
    if (existing != null) {
      data['id'] = existing.id;
      data['client_uuid'] = existing.clientUuid;
      await d.update('reports', data, where: 'id = ?', whereArgs: [existing.id]);
      await _log(d, existing.id, actor.username, 'updated:${report.status.label}', '');
      return existing.id!;
    } else {
      data.remove('id');
      if ((data['client_uuid'] as String).isEmpty) {
        data['client_uuid'] = PasswordHasher.generateUuid();
      }
      data['created_by'] = actor.id;
      final newId = await d.insert('reports', data);
      await _log(d, newId, actor.username, 'created:${report.status.label}', '');
      return newId;
    }
  }

  Future<int> countPendingSyncReports({required FmisUser user}) async {
    final d = await db;
    final whereParts = <String>["r.sync_status = 'pending_sync'"];
    final args = <Object?>[];
    if (user.isMandal) {
      whereParts.add('v.mandal = ?');
      args.add(user.mandal);
    } else if (user.isField) {
      whereParts.add('v.rsk_code = ?');
      args.add(user.rskCode);
    }
    final rows = await d.rawQuery('''
      SELECT COUNT(*) AS n
      FROM reports r
      JOIN villages v ON v.id = r.village_id
      WHERE ${whereParts.join(' AND ')}
    ''', args);
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<FodderReport>> listPendingSyncReports({
    required FmisUser user,
  }) async {
    final d = await db;
    final whereParts = <String>["r.sync_status = 'pending_sync'"];
    final args = <Object?>[];
    if (user.isMandal) {
      whereParts.add('v.mandal = ?');
      args.add(user.mandal);
    } else if (user.isField) {
      whereParts.add('v.rsk_code = ?');
      args.add(user.rskCode);
    }
    final rows = await d.rawQuery('''
      SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
      FROM reports r
      JOIN villages v ON v.id = r.village_id
      WHERE ${whereParts.join(' AND ')}
      ORDER BY r.updated_at ASC
    ''', args);
    return rows.map(FodderReport.fromMap).toList();
  }

  Future<void> markReportsSynced(Iterable<String> clientUuids) async {
    final ids = clientUuids.where((u) => u.trim().isNotEmpty).toSet().toList();
    if (ids.isEmpty) return;
    final d = await db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await d.update(
      'reports',
      {'sync_status': 'synced'},
      where: 'client_uuid IN ($placeholders)',
      whereArgs: ids,
    );
  }

  /// Inserts or updates a report pulled from the shared cloud database (D1).
  /// - Never silently overwrites local `pending_sync` edits.
  /// - Only overwrites existing `synced` / `local_only` rows when cloud
  ///   `updated_at` is newer (or equal when upgrading `local_only` -> `synced`).
  /// Returns true if a local row was inserted or updated.
  Future<bool> upsertReportFromCloud(Map<String, dynamic> cloud) async {
    final d = await db;
    final rskCode = (cloud['rsk_code'] ?? '').toString().trim();
    final villageName = (cloud['village'] ?? '').toString().trim();
    final period = (cloud['period'] ?? '').toString().trim();
    if (period.isEmpty || villageName.isEmpty) return false;

    final vRows = rskCode.isNotEmpty
        ? await d.query(
            'villages',
            where: 'rsk_code = ? AND village = ?',
            whereArgs: [rskCode, villageName],
            limit: 1,
          )
        : await d.query(
            'villages',
            where: 'village = ?',
            whereArgs: [villageName],
            limit: 1,
          );
    if (vRows.isEmpty) return false;
    final villageId = vRows.first['id'] as int;

    final cloudUuid = (cloud['client_uuid'] ?? '').toString().trim();
    FodderReport? existing;
    if (cloudUuid.isNotEmpty) {
      final byUuid = await d.rawQuery('''
        SELECT r.*, v.mandal, v.rsk_code, v.rsk_name, v.gp, v.village
        FROM reports r
        JOIN villages v ON v.id = r.village_id
        WHERE r.client_uuid = ?
        LIMIT 1
      ''', [cloudUuid]);
      if (byUuid.isNotEmpty) existing = FodderReport.fromMap(byUuid.first);
    }
    existing ??= await getReportForVillagePeriod(villageId, period);

    final cloudUpdated = (cloud['updated_at'] ?? '').toString().trim();
    if (existing != null) {
      if (existing.syncStatus == 'pending_sync') {
        // Preserve un-synced local offline edits.
        return false;
      }
      final cmp = _compareTimestamps(cloudUpdated, existing.updatedAt);
      if (existing.syncStatus == 'synced' && cmp <= 0) {
        return false;
      }
      if (existing.syncStatus == 'local_only' && cmp < 0) {
        return false;
      }
    }

    int asInt(String k) {
      final v = cloud[k];
      if (v is num) return v.toInt();
      return int.tryParse('$v') ?? 0;
    }

    double asDouble(String k) {
      final v = cloud[k];
      if (v is num) return v.toDouble();
      return double.tryParse('$v') ?? 0.0;
    }

    final rawWater = cloud['water_shortage'];
    final waterShortage =
        (rawWater == true || rawWater == 1 || '$rawWater' == '1') ? 1 : 0;

    final data = <String, Object?>{
      'village_id': villageId,
      'period': period,
      'vaa_name': (cloud['vaa_name'] ?? '').toString(),
      'vaha_name': (cloud['vaha_name'] ?? '').toString(),
      'cattle': asInt('cattle'),
      'buffalo': asInt('buffalo'),
      'sheep': asInt('sheep'),
      'goats': asInt('goats'),
      'dry_available': asDouble('dry_available'),
      'green_available': asDouble('green_available'),
      'dry_required': asDouble('dry_required'),
      'green_required': asDouble('green_required'),
      'ind_farmers': asInt('ind_farmers'),
      'ind_acres': asDouble('ind_acres'),
      'ind_expected_mt': asDouble('ind_expected_mt'),
      'comm_acres': asDouble('comm_acres'),
      'comm_expected_mt': asDouble('comm_expected_mt'),
      'tank_proposed_acres': asDouble('tank_proposed_acres'),
      'tank_sown_acres': asDouble('tank_sown_acres'),
      'tank_expected_mt': asDouble('tank_expected_mt'),
      'seed_variety': (cloud['seed_variety'] ?? FodderReport.seedVarieties.first).toString(),
      'seed_received_kg': asDouble('seed_received_kg'),
      'seed_distributed_kg': asDouble('seed_distributed_kg'),
      'seed_additional_kg': asDouble('seed_additional_kg'),
      'farmers_given_seed': asInt('farmers_given_seed'),
      'trough_total': asInt('trough_total'),
      'trough_water': asInt('trough_water'),
      'trough_repair': asInt('trough_repair'),
      'trough_additional': asInt('trough_additional'),
      'water_shortage': waterShortage,
      'drought_measures':
          (cloud['drought_measures'] ?? FodderReport.droughtMeasureOptions.first).toString(),
      'immediate_fodder_needed_mt': asDouble('immediate_fodder_needed_mt'),
      'remarks': (cloud['remarks'] ?? '').toString(),
      'status': ReportStatus.fromLabel((cloud['status'] ?? 'Submitted').toString()).label,
      'sync_status': 'synced',
      'review_note': (cloud['review_note'] ?? '').toString(),
      'verified_by': cloud['verified_by']?.toString(),
      'verified_at': cloud['verified_at']?.toString(),
      'updated_at': cloudUpdated.isNotEmpty ? cloudUpdated : DateTime.now().toUtc().toIso8601String(),
    };

    if (existing != null) {
      await d.update('reports', data, where: 'id = ?', whereArgs: [existing.id]);
      return true;
    } else {
      data['client_uuid'] =
          cloudUuid.isNotEmpty ? cloudUuid : PasswordHasher.generateUuid();
      await d.insert('reports', data);
      return true;
    }
  }

  static int _compareTimestamps(String a, String b) {
    final da = DateTime.tryParse(a);
    final db = DateTime.tryParse(b);
    if (da != null && db != null) {
      return da.toUtc().compareTo(db.toUtc());
    }
    return a.compareTo(b);
  }

  Future<void> verifyReport(int reportId, FmisUser actor) async {
    if (!actor.canVerify) {
      throw StateError('Only Mandal verifiers or District Admin can verify reports.');
    }
    final d = await db;
    final now = DateTime.now().toUtc().toIso8601String();
    await d.update(
      'reports',
      {
        'status': ReportStatus.verified.label,
        'sync_status': 'pending_sync',
        'verified_by': actor.username,
        'verified_at': now,
        'review_note': '',
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [reportId],
    );
    await _log(d, reportId, actor.username, 'verified', '');
  }

  Future<void> returnReportForRevision(
    int reportId,
    FmisUser actor,
    String note,
  ) async {
    if (!actor.canVerify) {
      throw StateError('Only Mandal verifiers or District Admin can return reports.');
    }
    final d = await db;
    final now = DateTime.now().toUtc().toIso8601String();
    await d.update(
      'reports',
      {
        'status': ReportStatus.needsRevision.label,
        'sync_status': 'pending_sync',
        'review_note': note.trim(),
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [reportId],
    );
    await _log(d, reportId, actor.username, 'returned', note.trim());
  }

  Future<void> _log(
    Database d,
    int? reportId,
    String actor,
    String action,
    String note,
  ) async {
    await d.insert('audit_log', {
      'report_id': reportId,
      'actor': actor,
      'action': action,
      'note': note,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> clearAllReports({required FmisUser actor}) async {
    if (!actor.isAdmin) throw StateError('Admin only');
    final d = await db;
    await d.delete('reports');
    await _log(d, null, actor.username, 'cleared_all_reports', '');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
