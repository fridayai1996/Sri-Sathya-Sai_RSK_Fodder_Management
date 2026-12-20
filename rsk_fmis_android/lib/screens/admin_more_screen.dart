import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_state.dart';
import '../data/csv_service.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'user_admin_screen.dart';
import 'village_admin_screen.dart';

class AdminMoreScreen extends StatelessWidget {
  final AppState state;
  const AdminMoreScreen({super.key, required this.state});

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
          text: 'Sri Sathya Sai District RSK Fodder Management export (${reports.length} rows).',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _editSyncUrl(BuildContext context) async {
    final ctrl = TextEditingController(text: state.syncUrl);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Optional Server Sync URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Configure an HTTPS district server URL later when production API deployment is approved. App works fully offline today.',
              style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'API Base URL',
                hintText: 'https://fmis.sss.ap.gov.in/api',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != null) {
      await state.setSyncUrl(saved);
    }
  }

  void _showRules(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Calculation Rules & Privacy'),
        content: const SingleChildScrollView(
          child: Text(
            '• One unique report per village per reporting month (YYYY-MM).\n\n'
            '• Dry and Green fodder are tracked separately and MUST NOT be added together.\n\n'
            '• 30-day gap = Available − Required (negative = deficit). District/Mandal deficit sums local village deficits so surpluses do not hide shortages.\n\n'
            '• Expected future production (individual + community + tank-bed) is EXCLUDED from current physical stock.\n\n'
            '• Critical shortage flag triggers when Dry OR Green available < 50% of 30-day requirement.\n\n'
            '• REVIEW flag triggers when troughs filled > total, repair > total, seed distributed > received, or tank-bed sown > proposed.\n\n'
            '• Privacy: Do NOT collect individual farmer names or phone numbers in baseline reports.\n\n'
            '• Pilot notice: Local SQLite storage with synthetic sample data — not production-authorized government software.',
            style: TextStyle(fontSize: 13, height: 1.45),
          ),
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Got it')),
        ],
      ),
    );
  }

  Future<void> _confirmClearReports(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Reports?'),
        content: const Text(
          'Removes all local village reports so you can start clean for a real pilot. Users and RSK village mappings are kept.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.critical),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear Reports'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await state.clearAllReports();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All reports cleared.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final user = state.currentUser!;

    return Scaffold(
      appBar: AppBar(title: Text(s.navMore)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.navy,
                    child: Text(
                      user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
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

          const SizedBox(height: 14),
          PilotBanner(text: s.pilotBanner),
          const SizedBox(height: 14),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.translate, color: AppColors.teal),
                  title: Text(s.language),
                  subtitle: Text(state.lang == AppLang.en ? 'English' : 'తెలుగు (Telugu)'),
                  trailing: Switch(
                    value: state.lang == AppLang.te,
                    onChanged: (isTe) =>
                        state.setLanguage(isTe ? AppLang.te : AppLang.en),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_outlined, color: AppColors.navy),
                  title: Text(s.exportCsv),
                  subtitle: const Text('38 Excel FORM RESPONSES + calculated audit columns'),
                  onTap: () => _exportCsv(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.cloud_sync_outlined, color: AppColors.teal),
                  title: Text(s.serverSync),
                  subtitle: Text(
                    state.syncUrl.isEmpty
                        ? 'Offline-only mode (local SQLite)'
                        : state.syncUrl,
                  ),
                  onTap: () => _editSyncUrl(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined, color: AppColors.navy),
                  title: Text(s.calculationRules),
                  onTap: () => _showRules(context),
                ),
              ],
            ),
          ),

          if (user.isAdmin) ...[
            const SizedBox(height: 14),
            SectionHeader(title: 'District Administration'),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.location_city_outlined, color: AppColors.teal),
                    title: Text(s.manageVillages),
                    subtitle: Text('${state.villages.length} villages loaded · Import RSK CSV'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => VillageAdminScreen(state: state)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.manage_accounts_outlined, color: AppColors.navy),
                    title: Text(s.manageUsers),
                    subtitle: const Text('Create Field / Mandal / Admin accounts'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => UserAdminScreen(state: state)),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.delete_sweep_outlined, color: AppColors.critical),
                    title: const Text(
                      'Clear Sample / All Reports',
                      style: TextStyle(color: AppColors.critical),
                    ),
                    subtitle: const Text('Reset reports before starting official pilot'),
                    onTap: () => _confirmClearReports(context),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.critical,
              side: BorderSide(color: AppColors.critical.withValues(alpha: 0.4)),
            ),
            onPressed: state.logout,
            icon: const Icon(Icons.logout),
            label: Text(s.signOut),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'SSS RSK FMIS Android Pilot · v1.0.0\nOffline-first SQLite · No live govt data bundled',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
