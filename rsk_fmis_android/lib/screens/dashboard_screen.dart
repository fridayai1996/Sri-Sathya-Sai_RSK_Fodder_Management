import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_state.dart';
import '../data/csv_service.dart';
import '../models/fodder_report.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/fodder_bar_chart.dart';
import 'village_admin_screen.dart';

class DashboardScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onNewReport;
  final void Function(FodderReport report) onOpenReport;
  final void Function(String filter) onFilterReports;
  final VoidCallback onOpenMandals;
  final VoidCallback onOpenMore;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onNewReport,
    required this.onOpenReport,
    required this.onFilterReports,
    required this.onOpenMandals,
    required this.onOpenMore,
  });

  List<String> _periodChoices() {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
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

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final user = state.currentUser!;
    final st = state.stats;
    final numFmt = NumberFormat('#,##0');
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);
    final adequateCount =
        (st.submittedReports - st.deficitVillages).clamp(0, st.submittedReports);

    // Unified alert definition shared by bell badge, bottom nav badge, and 'Alerts' filter
    final alerts = state.reports
        .where((r) =>
            r.status != ReportStatus.draft &&
            (r.isCritical ||
                r.needsDataReview ||
                r.status == ReportStatus.needsRevision))
        .toList();
    final alertCount = alerts.length;

    final periods = _periodChoices();
    if (!periods.contains(state.period)) periods.insert(0, state.period);

    return Scaffold(
      appBar: BrandedTopBar(
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              button: true,
              excludeSemantics: true,
              label: state.lang.name == 'en'
                  ? 'Switch language to Telugu'
                  : 'Switch language to English',
              child: TextButton(
                onPressed: state.toggleLanguage,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.navy,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  state.lang.name == 'en' ? 'తె' : 'EN',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                ),
              ),
            ),
            IconButton(
              tooltip: 'View $alertCount alerts requiring action',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () => onFilterReports('Alerts'),
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_none_rounded, size: 25),
                  if (alertCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                          decoration: const BoxDecoration(
                            color: AppColors.critical,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '$alertCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: state.reloadData,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            // Hero Banner with outdoor-safe dark scrim & flexible height for large text
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 156),
              child: IntrinsicHeight(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/dashboard_hero.jpg',
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(color: AppColors.navy),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            AppColors.navyDark.withValues(alpha: 0.90),
                            AppColors.navy.withValues(alpha: 0.80),
                            AppColors.navy.withValues(alpha: 0.35),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.82, 0.96, 1.0],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
                      child: FractionallySizedBox(
                        widthFactor: 0.84,
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.eco_rounded,
                                  color: AppColors.orangeOnDark,
                                  size: 26,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: RichText(
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    text: TextSpan(
                                      style: const TextStyle(
                                        fontSize: 25,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.5,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: s.wordmarkLead,
                                          style: const TextStyle(color: Colors.white),
                                        ),
                                        TextSpan(
                                          text: s.wordmarkTail,
                                          style: const TextStyle(color: AppColors.orangeOnDark),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              s.districtSubtitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              s.tagline,
                              style: const TextStyle(
                                color: AppColors.onDarkMuted,
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content body overlapping hero cleanly without trailing dead space
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
              child: Transform.translate(
                offset: const Offset(0, -22),
                child: Column(
                  children: [
                    Card(
                      elevation: 2,
                      shadowColor: AppColors.navy.withValues(alpha: 0.12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_rounded,
                              color: AppColors.navy,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user.role.label.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textSecondary,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  Text(
                                    user.scopeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                  Text(
                                    '${st.submittedReports}/${st.assignedVillages} · ${st.distinctRsks} RSKs',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Semantics(
                              label: s.reportingMonth,
                              child: Container(
                                constraints: const BoxConstraints(minHeight: 48),
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                decoration: BoxDecoration(
                                  color: AppColors.warnBg,
                                  borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                                  border: Border.all(color: AppColors.warnBorder),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: state.period,
                                    itemHeight: 48,
                                    style: const TextStyle(
                                      color: AppColors.warn,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    iconEnabledColor: AppColors.warn,
                                    items: periods
                                        .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) state.setPeriod(v);
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                    PilotBanner(text: s.pilotBanner),
                    const SizedBox(height: 12),

                    // 3-up Soft Tinted Status Snapshot Row (exact count-to-filter match!)
                    SectionHeader(
                      title: s.fodderStatus,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.ok,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            s.offlineReady,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ok,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: StatusSnapshotCard(
                            title: s.adequate,
                            count: '$adequateCount',
                            pillLabel: 'ADEQUATE',
                            icon: Icons.check_circle_rounded,
                            fg: AppColors.ok,
                            bg: AppColors.okBg,
                            border: AppColors.okBorder,
                            onTap: () => onFilterReports('Adequate'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatusSnapshotCard(
                            title: s.deficitVillages,
                            count: '${st.deficitVillages}',
                            pillLabel: 'DEFICIT',
                            icon: Icons.trending_down_rounded,
                            fg: AppColors.warn,
                            bg: AppColors.warnBg,
                            border: AppColors.warnBorder,
                            onTap: () => onFilterReports('Deficit'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatusSnapshotCard(
                            title: s.criticalShortages,
                            count: '${st.criticalVillages}',
                            pillLabel: 'CRITICAL',
                            icon: Icons.warning_amber_rounded,
                            fg: AppColors.critical,
                            bg: AppColors.criticalBg,
                            border: AppColors.criticalBorder,
                            onTap: () => onFilterReports('Critical'),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // 2x3 Bold Colorful Quick Action Grid with text-scale-aware height
                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent: 112 * textScale,
                      ),
                      children: [
                        QuickActionTile(
                          title: s.newReport,
                          subtitle: '37 fields',
                          icon: Icons.add_rounded,
                          color: AppColors.navy,
                          onTap: onNewReport,
                        ),
                        QuickActionTile(
                          title: s.pending,
                          subtitle: '${st.pendingVillages} villages',
                          icon: Icons.pending_actions_rounded,
                          color: AppColors.orangeAction,
                          onTap: () => onFilterReports('Pending'),
                        ),
                        QuickActionTile(
                          title: s.allReports,
                          subtitle: '${st.submittedReports} submitted',
                          icon: Icons.assignment_rounded,
                          color: AppColors.blueTile,
                          onTap: () => onFilterReports('All'),
                        ),
                        QuickActionTile(
                          title: s.reviewFlags,
                          subtitle: '${st.reviewFlags} checks',
                          icon: Icons.rule_rounded,
                          color: AppColors.critical,
                          onTap: () => onFilterReports('Review'),
                        ),
                        QuickActionTile(
                          title: user.isField ? s.navVillages : s.navMandals,
                          subtitle: user.isField ? user.rskCode : s.monthSummary,
                          icon: Icons.map_rounded,
                          color: AppColors.indigoTile,
                          onTap: onOpenMandals,
                        ),
                        QuickActionTile(
                          title: user.isAdmin ? s.importRskCsv : s.exportCsv,
                          subtitle: user.isAdmin ? 'RSK CSV' : '49 columns',
                          icon: user.isAdmin
                              ? Icons.upload_file_rounded
                              : Icons.download_rounded,
                          color: AppColors.teal,
                          onTap: () {
                            if (user.isAdmin) {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => VillageAdminScreen(state: state),
                                ),
                              );
                            } else {
                              _exportCsv(context);
                            }
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Separate Dry & Green Fodder 30-day stock cards
                    SectionHeader(title: s.monthSummary),
                    FodderComparisonCard(
                      title: s.dryFodder,
                      availLabel: s.dryAvailable,
                      reqLabel: s.dryRequired,
                      deficitLabel: s.dryDeficit,
                      availableMt: st.dryAvailableMt,
                      requiredMt: st.dryRequiredMt,
                      localDeficitMt: st.dryDeficitMt,
                      barColor: AppColors.dryColor,
                      bgTint: AppColors.dryLight,
                      icon: Icons.grass_rounded,
                    ),
                    const SizedBox(height: 10),
                    FodderComparisonCard(
                      title: s.greenFodder,
                      availLabel: s.greenAvailable,
                      reqLabel: s.greenRequired,
                      deficitLabel: s.greenDeficit,
                      availableMt: st.greenAvailableMt,
                      requiredMt: st.greenRequiredMt,
                      localDeficitMt: st.greenDeficitMt,
                      barColor: AppColors.greenColor,
                      bgTint: AppColors.greenLight,
                      icon: Icons.eco_outlined,
                    ),

                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.infoBg,
                        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                        border: Border.all(color: AppColors.infoBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.timeline_rounded,
                              color: AppColors.navy,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.expectedProduction,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navy,
                                  ),
                                ),
                                Text(
                                  s.excludedFromStock,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${st.expectedProductionMt.toStringAsFixed(1)} MT',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppColors.navy,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent: 132 * textScale,
                      ),
                      children: [
                        MetricCard(
                          label: s.cattleAndBuffalo,
                          value: numFmt.format(st.largeAnimals),
                          subtitle: 'Cattle ${st.cattle} · Buffaloes ${st.buffalo}',
                          icon: Icons.pets_rounded,
                          accent: AppColors.navy,
                        ),
                        MetricCard(
                          label: s.sheepAndGoats,
                          value: numFmt.format(st.smallRuminants),
                          subtitle: 'Sheep ${st.sheep} · Goats ${st.goats}',
                          icon: Icons.groups_rounded,
                          accent: AppColors.teal,
                        ),
                        MetricCard(
                          label: s.seedBalance,
                          value: '${st.seedBalanceKg.toStringAsFixed(1)} kg',
                          subtitle: 'Received − Distributed',
                          icon: Icons.spa_rounded,
                          accent: AppColors.greenColor,
                        ),
                        MetricCard(
                          label: s.emptyTroughs,
                          value: '${st.troughEmpty}',
                          subtitle:
                              '${s.repairTroughs}: ${st.troughRepair} · Fill: ${st.waterFillPct?.toStringAsFixed(0) ?? '-'}%',
                          icon: Icons.water_drop_rounded,
                          accent: AppColors.waterColor,
                        ),
                      ],
                    ),

                    if (alerts.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      SectionHeader(title: s.criticalAlerts),
                      ...alerts.map(
                        (r) {
                          final stripeColor = r.isCritical
                              ? AppColors.critical
                              : (r.status == ReportStatus.needsRevision
                                  ? AppColors.warn
                                  : AppColors.review);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => onOpenReport(r),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: BorderSide(color: stripeColor, width: 4.5),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(13),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${r.village} · ${r.mandal}',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.navy,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          if (r.isCritical)
                                            StatusBadge.critical()
                                          else if (r.status == ReportStatus.needsRevision)
                                            StatusBadge.forReportStatus(r.status)
                                          else
                                            StatusBadge.review(),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Dry gap ${r.dryGap.toStringAsFixed(1)} MT · Green gap ${r.greenGap.toStringAsFixed(1)} MT · Empty troughs ${r.troughsEmpty}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      if (r.needsDataReview) ...[
                                        const SizedBox(height: 5),
                                        Row(
                                          children: [
                                            StatusBadge.review(),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                r.reviewIssues.first,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  color: AppColors.review,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
