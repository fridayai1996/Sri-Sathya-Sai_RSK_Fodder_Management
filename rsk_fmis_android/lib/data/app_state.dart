import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../models/fodder_report.dart';
import '../models/summary.dart';
import '../models/user.dart';
import '../models/village.dart';
import '../services/cloud_sync_service.dart';
import '../services/update_service.dart';
import 'fmis_database.dart';
import 'seed_data.dart';

class AppState extends ChangeNotifier {
  final FmisDatabase database;

  AppState(this.database);

  bool initialized = false;
  bool loading = false;
  bool syncing = false;
  AppLang lang = AppLang.en;
  FmisUser? currentUser;
  String period = SeedData.currentPeriod();
  String syncUrl = UpdateService.defaultServerUrl;
  String cloudToken = '';
  String appVersion = '1.3.2';
  String? lastSyncTime;
  int pendingSyncCount = 0;
  bool? cloudOnline; // null = unchecked, true = online, false = offline
  bool checkingHealth = false;
  bool googleEnabled = false;
  AppUpdateInfo? availableUpdate;
  bool _updateCheckedThisSession = false;

  List<Village> villages = [];
  List<FodderReport> reports = [];

  AppStrings get s => AppStrings(lang);

  DashboardStats get stats => DashboardStats.compute(villages, reports);
  List<MandalSummaryRow> get mandalSummaries =>
      MandalSummaryRow.computeAll(villages, reports);

  List<Village> get pendingVillages {
    final reportedIds = reports
        .where((r) => r.status != ReportStatus.draft)
        .map((r) => r.villageId)
        .toSet();
    return villages
        .where((v) => v.active && v.id != null && !reportedIds.contains(v.id))
        .toList();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('fmis_lang') ?? 'en';
    lang = langCode == 'te' ? AppLang.te : AppLang.en;
    final storedUrl = prefs.getString('fmis_sync_url') ?? '';
    syncUrl = storedUrl.isEmpty ? UpdateService.defaultServerUrl : storedUrl;
    cloudToken = prefs.getString('fmis_cloud_token') ?? '';
    lastSyncTime = prefs.getString('fmis_last_sync');
    period = prefs.getString('fmis_period') ?? SeedData.currentPeriod();
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.version.isNotEmpty) appVersion = info.version;
    } catch (_) {}
    final uid = prefs.getInt('fmis_uid');
    if (uid != null) {
      final user = await database.getUserById(uid);
      if (user != null && user.active) {
        currentUser = user;
        await reloadData();
      }
    }
    initialized = true;
    notifyListeners();
    unawaited(_refreshServerConfig());
  }

  Future<void> _refreshServerConfig() async {
    try {
      final cfg = await CloudSyncService.fetchConfig(syncUrl);
      if (googleEnabled != cfg.googleEnabled) {
        googleEnabled = cfg.googleEnabled;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setLanguage(AppLang next) async {
    lang = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fmis_lang', next == AppLang.te ? 'te' : 'en');
    notifyListeners();
  }

  Future<void> toggleLanguage() =>
      setLanguage(lang == AppLang.en ? AppLang.te : AppLang.en);

  Future<void> setPeriod(String next) async {
    period = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fmis_period', next);
    await reloadData();
  }

  Future<void> setSyncUrl(String url) async {
    syncUrl = url.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('fmis_sync_url', syncUrl);
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    loading = true;
    notifyListeners();
    try {
      // Authenticate locally first for instant offline support, then silently grab cloud token if reachable.
      final user = await database.authenticate(username, password);
      if (user == null) {
        // Fallback: try cloud login (supports users created on the Web Portal)
        try {
          final cloud = await CloudSyncService.loginWithPassword(
            baseUrl: syncUrl,
            username: username,
            password: password,
          );
          if (cloud != null) {
            final u = cloud['user'] as Map<String, dynamic>;
            final localUser = await database.upsertCloudUser(
              username: (u['username'] ?? username).toString(),
              displayName: (u['display_name'] ?? username).toString(),
              role: UserRole.fromCode((u['role'] ?? 'field').toString()),
              mandal: (u['mandal'] ?? '').toString(),
              rskCode: (u['rsk_code'] ?? '').toString(),
            );
            currentUser = localUser;
            cloudToken = (cloud['token'] ?? '').toString();
            final prefs = await SharedPreferences.getInstance();
            if (localUser.id != null) await prefs.setInt('fmis_uid', localUser.id!);
            if (cloudToken.isNotEmpty) await prefs.setString('fmis_cloud_token', cloudToken);
            await reloadData();
            unawaited(_autoSyncIfOnline());
            return true;
          }
        } catch (_) {}
        return false;
      }
      currentUser = user;
      final prefs = await SharedPreferences.getInstance();
      if (user.id != null) await prefs.setInt('fmis_uid', user.id!);
      await reloadData();
      // Best-effort cloud session token (non-blocking for offline field work)
      try {
        final cloud = await CloudSyncService.loginWithPassword(
          baseUrl: syncUrl,
          username: username,
          password: password,
        );
        if (cloud != null) {
          cloudToken = (cloud['token'] ?? '').toString();
          await prefs.setString('fmis_cloud_token', cloudToken);
          unawaited(_autoSyncIfOnline());
        }
      } catch (_) {}
      return true;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<String?> loginWithGoogle() async {
    loading = true;
    notifyListeners();
    try {
      final cfg = await CloudSyncService.fetchConfig(syncUrl);
      if (!cfg.googleEnabled || cfg.googleClientId == null || cfg.googleClientId!.isEmpty) {
        return 'Google Sign-In is currently unavailable. Please sign in with your username and password.';
      }
      final serverClientId = cfg.googleClientId!.split(',').first.trim();
      await GoogleSignIn.instance.initialize(serverClientId: serverClientId);
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return 'Google did not return an ID token. Check Android SHA-1 OAuth configuration.';
      }
      final cloud = await CloudSyncService.loginWithGoogleIdToken(
        baseUrl: syncUrl,
        idToken: idToken,
      );
      final u = cloud['user'] as Map<String, dynamic>;
      final localUser = await database.upsertCloudUser(
        username: (u['username'] ?? account.email).toString(),
        displayName: (u['display_name'] ?? account.displayName ?? account.email).toString(),
        role: UserRole.fromCode((u['role'] ?? 'field').toString()),
        mandal: (u['mandal'] ?? '').toString(),
        rskCode: (u['rsk_code'] ?? '').toString(),
      );
      currentUser = localUser;
      cloudToken = (cloud['token'] ?? '').toString();
      final prefs = await SharedPreferences.getInstance();
      if (localUser.id != null) await prefs.setInt('fmis_uid', localUser.id!);
      await prefs.setString('fmis_cloud_token', cloudToken);
      await reloadData();
      unawaited(_autoSyncIfOnline());
      return null;
    } catch (_) {
      return 'Google Sign-In could not complete. Please check your connection and try again.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<AppUpdateInfo?> checkForUpdates({bool silent = false}) async {
    if (silent && _updateCheckedThisSession) return availableUpdate;
    _updateCheckedThisSession = true;
    final info = await UpdateService.checkForUpdate(
      currentVersion: appVersion,
      serverUrl: syncUrl,
    );
    availableUpdate = info;
    notifyListeners();
    return info;
  }

  Future<void> refreshCloudHealth() async {
    if (checkingHealth) return;
    final target = syncUrl.trim();
    if (target.isEmpty) {
      cloudOnline = false;
      notifyListeners();
      return;
    }
    checkingHealth = true;
    notifyListeners();
    try {
      final health = await CloudSyncService.checkCloudHealth(target);
      cloudOnline = health.ok && health.dbOk;
    } catch (_) {
      cloudOnline = false;
    } finally {
      checkingHealth = false;
      notifyListeners();
    }
  }

  Future<void> _autoSyncIfOnline() async {
    if (currentUser == null || cloudToken.isEmpty || syncing) return;
    try {
      await syncWithCloud();
    } catch (_) {}
  }

  Future<SyncResult> syncWithCloud() async {
    final user = currentUser;
    if (user == null) return const SyncResult(message: 'Sign in first.');
    if (cloudToken.isEmpty) {
      return const SyncResult(
        message: 'Sign in while online to activate cloud sync with the shared D1 database.',
      );
    }
    if (syncing) {
      return const SyncResult(message: 'Sync already in progress.');
    }
    syncing = true;
    notifyListeners();
    try {
      // 1. Pull latest shared villages first so cloud reports map cleanly.
      final cloudVillages = await CloudSyncService.pullVillages(
        baseUrl: syncUrl,
        token: cloudToken,
      );
      if (cloudVillages.isNotEmpty) {
        await database.upsertVillagesBulk(cloudVillages);
      }

      // 2. Push local pending_sync reports via batch endpoint (with single-POST fallback).
      final pendingLocal = await database.listPendingSyncReports(user: user);
      var pushed = 0;
      var skipped = 0;
      var conflicts = 0;
      if (pendingLocal.isNotEmpty) {
        final batch = await CloudSyncService.syncReportsBatch(
          baseUrl: syncUrl,
          token: cloudToken,
          reports: pendingLocal,
        );
        final toMarkSynced = [
          ...batch.syncedUuids,
          ...batch.alreadySyncedUuids,
        ];
        if (toMarkSynced.isNotEmpty) {
          await database.markReportsSynced(toMarkSynced);
        }
        pushed = batch.syncedUuids.length;
        skipped = batch.skipped;
        conflicts = batch.conflicts;
      }

      // 3. Two-way pull: merge cloud reports into local SQLite
      //    (respects newer updated_at and never overwrites local pending_sync edits).
      final cloudReports = await CloudSyncService.pullReports(
        baseUrl: syncUrl,
        token: cloudToken,
      );
      var pulledReports = 0;
      for (final m in cloudReports) {
        final merged = await database.upsertReportFromCloud(m);
        if (merged) pulledReports++;
      }

      cloudOnline = true;
      final now = DateTime.now().toIso8601String().substring(0, 16).replaceAll('T', ' ');
      lastSyncTime = now;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fmis_last_sync', now);
      await reloadData();

      final parts = <String>[
        'Pushed $pushed',
        'pulled $pulledReports report(s)',
        '${cloudVillages.length} village(s)',
      ];
      if (skipped > 0) parts.add('$skipped skipped');
      if (conflicts > 0) parts.add('$conflicts conflict(s)');
      return SyncResult(
        pushed: pushed,
        skipped: skipped,
        conflicts: conflicts,
        pulledVillages: cloudVillages.length,
        pulledReports: pulledReports,
        message: 'Synced: ${parts.join(', ')}.',
      );
    } on CloudAuthException catch (e) {
      cloudToken = '';
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('fmis_cloud_token');
      return SyncResult(message: e.message);
    } catch (_) {
      cloudOnline = false;
      return const SyncResult(
        message: 'Unable to reach cloud database. Local offline data is safe — try again when online.',
      );
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prevToken = cloudToken;
    if (prevToken.isNotEmpty) {
      unawaited(CloudSyncService.logout(baseUrl: syncUrl, token: prevToken));
    }
    currentUser = null;
    cloudToken = '';
    villages = [];
    reports = [];
    pendingSyncCount = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('fmis_uid');
    await prefs.remove('fmis_cloud_token');
    notifyListeners();
  }

  Future<void> reloadData() async {
    final user = currentUser;
    if (user == null) return;
    villages = await database.listVillagesForUser(user);
    reports = await database.listReports(user: user, period: period);
    pendingSyncCount = await database.countPendingSyncReports(user: user);
    notifyListeners();
  }

  Future<List<FodderReport>> allReportsForExport() async {
    final user = currentUser;
    if (user == null) return [];
    return database.listReports(user: user, period: null);
  }

  Future<void> saveReport(FodderReport report) async {
    final user = currentUser;
    if (user == null) return;
    await database.saveReport(report, actor: user);
    if (report.period != period) {
      period = report.period;
    }
    await reloadData();
    unawaited(_autoSyncIfOnline());
  }

  Future<void> verifyReport(int id) async {
    final user = currentUser;
    if (user == null) return;
    await database.verifyReport(id, user);
    await reloadData();
    unawaited(_autoSyncIfOnline());
  }

  Future<void> returnReport(int id, String note) async {
    final user = currentUser;
    if (user == null) return;
    await database.returnReportForRevision(id, user, note);
    await reloadData();
    unawaited(_autoSyncIfOnline());
  }

  Future<void> addVillage(Village v) async {
    await database.addVillage(v);
    await reloadData();
  }

  Future<void> setVillageActive(int id, bool active) async {
    await database.setVillageActive(id, active);
    await reloadData();
  }

  Future<int> importVillages(List<Village> items) async {
    final count = await database.upsertVillagesBulk(items);
    await reloadData();
    return count;
  }

  Future<void> clearAllReports() async {
    final user = currentUser;
    if (user == null) return;
    await database.clearAllReports(actor: user);
    await reloadData();
  }
}
