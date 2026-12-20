import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_strings.dart';
import '../models/fodder_report.dart';
import '../models/summary.dart';
import '../models/user.dart';
import '../models/village.dart';
import 'fmis_database.dart';
import 'seed_data.dart';

class AppState extends ChangeNotifier {
  final FmisDatabase database;

  AppState(this.database);

  bool initialized = false;
  bool loading = false;
  AppLang lang = AppLang.en;
  FmisUser? currentUser;
  String period = SeedData.currentPeriod();
  String syncUrl = '';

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
    syncUrl = prefs.getString('fmis_sync_url') ?? '';
    period = prefs.getString('fmis_period') ?? SeedData.currentPeriod();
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
      final user = await database.authenticate(username, password);
      if (user == null) return false;
      currentUser = user;
      final prefs = await SharedPreferences.getInstance();
      if (user.id != null) await prefs.setInt('fmis_uid', user.id!);
      await reloadData();
      return true;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    currentUser = null;
    villages = [];
    reports = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('fmis_uid');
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
