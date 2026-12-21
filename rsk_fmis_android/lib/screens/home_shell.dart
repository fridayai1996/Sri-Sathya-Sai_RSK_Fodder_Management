import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/app_state.dart';
import '../models/fodder_report.dart';
import '../models/village.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import 'admin_more_screen.dart';
import 'dashboard_screen.dart';
import 'mandal_summary_screen.dart';
import 'report_form_screen.dart';
import 'reports_screen.dart';

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});

  static Future<void> showUpdateDialog(
    BuildContext context,
    String currentVersion,
    AppUpdateInfo info,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: !info.forceUpdate,
      builder: (ctx) => PopScope(
        canPop: !info.forceUpdate,
        child: AlertDialog(
          title: Text(
            info.forceUpdate
                ? 'Required update: v${info.version}'
                : 'Update available: v${info.version}',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Installed: v$currentVersion → Latest: v${info.version}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (info.forceUpdate) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'This update is required to continue using the app.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.critical,
                    ),
                  ),
                ],
                if (info.releaseNotes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    info.releaseNotes,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
                if (info.sha256 != null && info.sha256!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'SHA-256 Checksum',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    info.sha256!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (!info.forceUpdate)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Later'),
              ),
            ElevatedButton.icon(
              onPressed: () async {
                if (!UpdateService.isHttpsUrl(info.downloadUrl)) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text('Blocked non-HTTPS update URL.'),
                      ),
                    );
                  }
                  return;
                }
                final uri = Uri.parse(info.downloadUrl.trim());
                await launchUrl(uri, mode: LaunchMode.externalApplication);
                if (ctx.mounted && !info.forceUpdate) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.system_update_rounded, size: 18),
              label: const Text('Update now'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  String? _reportFilter;
  String? _mandalFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _silentUpdateCheck());
  }

  Future<void> _silentUpdateCheck() async {
    final info = await widget.state.checkForUpdates(silent: true);
    if (info != null && mounted) {
      await HomeShell.showUpdateDialog(context, widget.state.appVersion, info);
    }
  }

  Future<void> _openReportForm({Village? village, FodderReport? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReportFormScreen(
          state: widget.state,
          initialVillage: village,
          existingReport: existing,
        ),
      ),
    );
  }

  void _goToReports({String? filter, String? mandal}) {
    setState(() {
      _reportFilter = filter;
      _mandalFilter = mandal;
      _index = 1;
    });
  }

  void _goToTab(int idx) => setState(() => _index = idx);

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final user = widget.state.currentUser!;
    final alertCount = widget.state.reports
        .where((r) =>
            r.status != ReportStatus.draft &&
            (r.isCritical ||
                r.needsDataReview ||
                r.status == ReportStatus.needsRevision))
        .length;

    final pages = [
      DashboardScreen(
        state: widget.state,
        onNewReport: () => _openReportForm(),
        onOpenReport: (r) => _openReportForm(existing: r),
        onFilterReports: (f) => _goToReports(filter: f),
        onOpenMandals: () => _goToTab(2),
        onOpenMore: () => _goToTab(3),
      ),
      ReportsScreen(
        state: widget.state,
        initialFilter: _reportFilter,
        initialMandal: _mandalFilter,
        onClearExternalFilters: () => setState(() {
          _reportFilter = null;
          _mandalFilter = null;
        }),
        onNewReport: () => _openReportForm(),
        onOpenReport: (r) => _openReportForm(existing: r),
        onStartVillageReport: (v) => _openReportForm(village: v),
      ),
      MandalSummaryScreen(
        state: widget.state,
        onOpenMandalReports: (m) => _goToReports(mandal: m),
      ),
      AdminMoreScreen(state: widget.state),
    ];

    final tabs = [
      (s.navDashboard, Icons.home_outlined, Icons.home_rounded, 0),
      (s.navReports, Icons.assignment_outlined, Icons.assignment_rounded, alertCount),
      (
        user.isField ? s.navVillages : s.navMandals,
        user.isField ? Icons.location_on_outlined : Icons.map_outlined,
        user.isField ? Icons.location_on_rounded : Icons.map_rounded,
        0,
      ),
      (s.navMore, Icons.more_horiz_rounded, Icons.more_horiz_rounded, 0),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      // Branded bottom navigation bar with crisp top orange indicator bar (matching Images 3, 5, 7)
      bottomNavigationBar: Material(
        color: AppColors.surface,
        elevation: 8,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.borderSubtle)),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Row(
                children: List.generate(tabs.length, (i) {
                  final selected = i == _index;
                  final (label, icon, activeIcon, badge) = tabs[i];
                  return Expanded(
                    child: Semantics(
                      selected: selected,
                      button: true,
                      excludeSemantics: true,
                      label: badge > 0 ? '$label, $badge alerts' : label,
                      child: InkWell(
                        onTap: () => _goToTab(i),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Top orange active indicator line
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              height: 3.5,
                              width: selected ? 44 : 0,
                              decoration: BoxDecoration(
                                color: selected ? AppColors.orangeTab : Colors.transparent,
                                borderRadius: const BorderRadius.vertical(
                                  bottom: Radius.circular(3),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? AppColors.orangeSoft
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          selected ? activeIcon : icon,
                                          size: 22,
                                          color: selected
                                              ? AppColors.orangeAction
                                              : AppColors.textSecondary,
                                        ),
                                      ),
                                      if (badge > 0)
                                        Positioned(
                                          right: 4,
                                          top: -2,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: const BoxDecoration(
                                              color: AppColors.critical,
                                              borderRadius: BorderRadius.all(
                                                Radius.circular(999),
                                              ),
                                            ),
                                            child: Text(
                                              '$badge',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: selected
                                          ? AppColors.orangeAction
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
