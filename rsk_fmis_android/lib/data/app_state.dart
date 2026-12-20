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
  String appVersion = '1.2.0';
  String? lastSyncTime;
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
        return 'Google Sign-In is ready in code, but GOOGLE_CLIENT_ID is not yet configured on the server. Use username/password or ask your admin to add the OAuth Client ID.';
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
      return null;
    } catch (e) {
      return 'Google Sign-In could not complete: $e';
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

  Future<SyncResult> syncWithCloud() async {
    final user = currentUser;
    if (user == null) return const SyncResult(message: 'Sign in first.');
    if (cloudToken.isEmpty) {
      return const SyncResult(
        message: 'Sign in while online to activate cloud sync with the shared D1 database.',
      );
    }
    syncing = true;
    notifyListeners();
    try {
      final cloudVillages = await CloudSyncService.pullVillages(
        baseUrl: syncUrl,
        token: cloudToken,
      );
      if (cloudVillages.isNotEmpty) {
        await database.upsertVillagesBulk(cloudVillages);
      }
      final allLocal = await database.listReports(user: user, period: null);
      var pushed = 0;
      for (final r in allLocal) {
        if (await CloudSyncService.pushReport(
          baseUrl: syncUrl,
          token: cloudToken,
          r: r,
        )) {
          pushed++;
        }
      }
      final now = DateTime.now().toIso8601String().substring(0, 16).replaceAll('T', ' ');
      lastSyncTime = now;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('fmis_last_sync', now);
      await reloadData();
      return SyncResult(
        pushed: pushed,
        pulledVillages: cloudVillages.length,
        message: 'Synced $pushed report(s) and ${cloudVillages.length} village(s) with cloud DB.',
      );
    } catch (_) {
      return const SyncResult(
        message: 'Unable to reach cloud database. Local offline data is safe — try again when online.',
      );
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    currentUser = null;
    cloudToken = '';
    villages = [];
    reports = [];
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
  }

  Future<void> verifyReport(int id) async {
    final user = currentUser;
    if (user == null) return;
    await database.verifyReport(id, user);
    await reloadData();
  }

  Future<void> returnReport(int id, String note) async {
    final user = currentUser;
    if (user == null) return;
    await database.returnReportForRevision(id, user, note);
    await reloadData();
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
