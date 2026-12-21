import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../data/csv_service.dart';
import '../l10n/app_strings.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'home_shell.dart';
import 'user_admin_screen.dart';
import 'village_admin_screen.dart';

class AdminMoreScreen extends StatefulWidget {
  final AppState state;
  const AdminMoreScreen({super.key, required this.state});

  @override
  State<AdminMoreScreen> createState() => _AdminMoreScreenState();
}

class _AdminMoreScreenState extends State<AdminMoreScreen> {
  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) state.refreshCloudHealth();
    });
  }

  Future<void> _exportCsv(BuildContext context) async {
    try {
      final reports = await state.allReportsForExport();
      final csv = CsvService.exportReportsCsv(reports);
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final file = File('${dir.path}/sss_rsk_fodder_reports_$stamp.csv');
      await file.writeAsString(csv);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: 'SSS RSK Fodder Reports ($stamp)',
          text: 'Sri Sathya Sai District RSK Fodder export (${reports.length} rows).',
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(state.s.exportCsvError)),
        );
      }
    }
  }

  Future<void> _editSyncUrl(BuildContext context) async {
    final s = state.s;
    final ctrl = TextEditingController(text: state.syncUrl);
    String? urlError;
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(s.serverSync),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter an HTTPS district server URL once production API deployment is approved. Leave blank to stay offline.',
                style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: 'API base URL',
                  hintText: 'https://fmis.sss.ap.gov.in/api',
                  errorText: urlError,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(s.cancel),
            ),
            ElevatedButton(
              onPressed: () {
                final v = ctrl.text.trim();
                if (v.isNotEmpty && !UpdateService.isHttpsUrl(v)) {
                  setLocal(() => urlError = 'Enter a valid URL starting with https://');
                  return;
                }
                Navigator.pop(ctx, v);
              },
              child: const Text('Save URL'),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (saved != null) {
      await state.setSyncUrl(saved);
      await state.refreshCloudHealth();
    }
  }

  Future<void> _syncCloud(BuildContext context) async {
    final res = await state.syncWithCloud();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message)));
    }
  }

  Future<void> _checkUpdates(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Checking for updates...')),
    );
    final info = await state.checkForUpdates(silent: false);
    if (!context.mounted) return;
    if (info == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('You are on the latest version (v${state.appVersion}).')),
      );
      return;
    }
    await HomeShell.showUpdateDialog(context, state.appVersion, info);
  }

  Future<void> _openWebPortal({String fragment = ''}) async {
    final base = state.syncUrl.trim().isEmpty
        ? UpdateService.defaultServerUrl
        : state.syncUrl.trim();
    final target = fragment.isEmpty ? base : '$base$fragment';
    if (!UpdateService.isHttpsUrl(target)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Blocked non-HTTPS portal URL.')),
        );
      }
      return;
    }
    final uri = Uri.parse(target);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _showRules(BuildContext context) {
    final s = state.s;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.calculationRules),
        content: const SingleChildScrollView(
          child: Text(
            '• One unique report per village per reporting month (YYYY-MM).\n\n'
            '• Dry and Green fodder are tracked separately and never combined.\n\n'
            '• 30-day gap = Available − Required (negative = deficit). District and Mandal deficits sum local village deficits so surpluses do not hide shortages.\n\n'
            '• Expected future production (individual + community + tank-bed) is excluded from current physical stock.\n\n'
            '• Critical shortage flag triggers when Dry or Green available is below 50% of 30-day requirement.\n\n'
            '• REVIEW flag triggers when troughs filled > total, repair > total, seed distributed > received, or tank-bed sown > proposed.\n\n'
            '• Privacy: No individual farmer names or phone numbers are collected.\n\n'
            '• Pilot notice: Offline storage on this device with sample data — not production-authorized government software.',
            style: TextStyle(fontSize: 13, height: 1.45),
          ),
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: Text(s.close)),
        ],
      ),
    );
  }

  Future<void> _confirmClearReports(BuildContext context) async {
    final s = state.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete all village reports?'),
        content: const Text(
          'This permanently deletes every village report across all months from this device and cannot be undone. Users and RSK mappings are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.critical),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete reports'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await state.clearAllReports();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All local reports deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final user = state.currentUser!;

    return Scaffold(
      appBar: BrandedTopBar(title: s.navMore),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: CircleAvatar(
                            radius: 26,
                            backgroundColor: AppColors.navy,
                            child: Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              Text(
                                '${user.role.label} · ${user.scopeLabel}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),
                PilotBanner(text: s.pilotBanner),
                const SizedBox(height: 12),

                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.translate_rounded, color: AppColors.navy),
                        title: Text(s.language, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          state.lang == AppLang.te ? 'Showing Telugu labels' : 'Showing English labels',
                        ),
                        value: state.lang == AppLang.te,
                        onChanged: (isTe) =>
                            state.setLanguage(isTe ? AppLang.te : AppLang.en),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.download_rounded, color: AppColors.teal),
                        title: Text(s.exportCsv, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: const Text('49-column Excel-compatible report export'),
                        onTap: () => _exportCsv(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.sync_rounded, color: AppColors.teal),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                state.pendingSyncCount > 0
                                    ? 'Sync with cloud database · ${state.pendingSyncCount} pending'
                                    : 'Sync with cloud database',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (state.cloudOnline != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: state.cloudOnline!
                                      ? AppColors.okBg
                                      : AppColors.criticalBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  state.cloudOnline! ? 'Online' : 'Offline',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: state.cloudOnline!
                                        ? AppColors.ok
                                        : AppColors.critical,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        subtitle: Text(
                          state.syncing
                              ? 'Syncing...'
                              : (state.lastSyncTime != null
                                  ? 'Last synced: ${state.lastSyncTime}'
                                  : 'Push local reports & pull shared villages'),
                        ),
                        trailing: state.syncing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: state.syncing ? null : () => _syncCloud(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.system_update_rounded, color: AppColors.orangeAction),
                        title: const Text('Check for app updates', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          state.availableUpdate != null
                              ? 'New version v${state.availableUpdate!.version} available'
                              : 'Installed version: v${state.appVersion}',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _checkUpdates(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.open_in_browser_rounded, color: AppColors.navy),
                        title: const Text('Open web portal', style: TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          state.syncUrl.isEmpty ? UpdateService.defaultServerUrl : state.syncUrl,
                        ),
                        onTap: _openWebPortal,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.cloud_sync_rounded, color: AppColors.navy),
                        title: Text(s.serverSync, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          state.syncUrl.isEmpty
                              ? 'Offline-only mode on this device'
                              : state.syncUrl,
                        ),
                        onTap: () => _editSyncUrl(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.menu_book_rounded, color: AppColors.navy),
                        title: Text(s.calculationRules, style: const TextStyle(fontWeight: FontWeight.w600)),
                        onTap: () => _showRules(context),
                      ),
                    ],
                  ),
                ),

                if (user.isAdmin) ...[
                  const SizedBox(height: 14),
                  const SectionHeader(title: 'District administration'),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.location_city_rounded, color: AppColors.teal),
                          title: Text(s.manageVillages, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('${state.villages.length} villages loaded · ${s.importRskCsv}'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => VillageAdminScreen(state: state)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.manage_accounts_rounded, color: AppColors.navy),
                          title: Text(s.manageUsers, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('Create local Field, Mandal, and Admin accounts'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => UserAdminScreen(state: state)),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.admin_panel_settings_rounded, color: AppColors.teal),
                          title: const Text('Cloud User Management (Web)', style: TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: const Text('Manage cloud & Google accounts, scopes, and audit log'),
                          trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                          onTap: () => _openWebPortal(),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(Icons.delete_sweep_rounded, color: AppColors.critical),
                          title: Text(
                            s.deleteAllReports,
                            style: const TextStyle(color: AppColors.critical, fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text('Permanently removes sample and entered reports'),
                          onTap: () => _confirmClearReports(context),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.critical,
                    side: const BorderSide(color: AppColors.criticalBorder, width: 1.4),
                  ),
                  onPressed: state.logout,
                  icon: const Icon(Icons.logout_rounded),
                  label: Text(s.signOut),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          const ApGovtFooterBar(),
        ],
      ),
    );
  }
}
