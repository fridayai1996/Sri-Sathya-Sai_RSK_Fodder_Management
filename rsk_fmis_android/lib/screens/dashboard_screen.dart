import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/app_state.dart';
import '../models/fodder_report.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/fodder_bar_chart.dart';

class DashboardScreen extends StatelessWidget {
  final AppState state;
  final VoidCallback onNewReport;
  final void Function(FodderReport report) onOpenReport;
  final void Function(String filter) onFilterReports;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onNewReport,
    required this.onOpenReport,
    required this.onFilterReports,
  });

  List<String> _periodChoices() {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final user = state.currentUser!;
    final st = state.stats;
    final numFmt = NumberFormat('#,##0');

    final alerts = state.reports
        .where((r) =>
            r.status != ReportStatus.draft &&
            (r.isCritical || r.needsDataReview || r.status == ReportStatus.needsRevision))
        .toList();

    final periods = _periodChoices();
    if (!periods.contains(state.period)) periods.insert(0, state.period);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.appTitle),
            Text(
              '${user.role.label} · ${user.scopeLabel}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: state.toggleLanguage,
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: Text(
              state.lang.name == 'en' ? 'తె' : 'EN',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: state.reloadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: state.reloadData,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
          children: [
            PilotBanner(text: s.pilotBanner),
            const SizedBox(height: 12),

            // Period selector & Coverage Hero Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.navy, AppColors.teal],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.reportingMonth,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: state.period,
                            dropdownColor: AppColors.navy,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                            iconEnabledColor: Colors.white,
                            items: periods
                                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) state.setPeriod(v);
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${st.submittedReports}/${st.assignedVillages}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          '${st.coveragePct.toStringAsFixed(0)}% reported (${st.distinctRsks} RSKs)',
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: st.assignedVillages == 0
                          ? 0
                          : (st.submittedReports / st.assignedVillages).clamp(0, 1),
                      minHeight: 8,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5EEAD4)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _HeroChip(
                        label: '${s.verified}: ${st.verifiedReports}',
                        onTap: () => onFilterReports('Verified'),
                      ),
                      _HeroChip(
                        label: '${s.pending}: ${st.pendingVillages}',
                        onTap: () => onFilterReports('Pending'),
                      ),
                      if (st.draftReports > 0)
                        _HeroChip(
                          label: '${s.draft}: ${st.draftReports}',
                          onTap: () => onFilterReports('Draft'),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Alert counters row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onFilterReports('Critical'),
                    child: MetricCard(
                      label: s.criticalShortages,
                      value: '${st.criticalVillages}',
                      icon: Icons.warning_amber_rounded,
                      accent: AppColors.critical,
                      tint: st.criticalVillages > 0 ? AppColors.criticalBg : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onFilterReports('Deficit'),
                    child: MetricCard(
                      label: s.deficitVillages,
                      value: '${st.deficitVillages}',
                      icon: Icons.trending_down,
                      accent: AppColors.warn,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onFilterReports('Review'),
                    child: MetricCard(
                      label: s.reviewFlags,
                      value: '${st.reviewFlags}',
                      icon: Icons.rule,
                      accent: const Color(0xFF6D28D9),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // Separate Dry & Green Fodder cards (strict domain rule!)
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
              icon: Icons.grass,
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

            const SizedBox(height: 12),

            // Future expected production banner (distinct from current physical stock)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.tealLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.teal.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timeline, color: AppColors.teal, size: 26),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.expectedProduction,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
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
                  Text(
                    '${st.expectedProductionMt.toStringAsFixed(1)} MT',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Livestock, Seed & Water KPI grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                MetricCard(
                  label: s.cattleAndBuffalo,
                  value: numFmt.format(st.largeAnimals),
                  subtitle: 'Cattle ${st.cattle} · Buff ${st.buffalo}',
                  icon: Icons.pets,
                  accent: AppColors.navy,
                ),
                MetricCard(
                  label: s.sheepAndGoats,
                  value: numFmt.format(st.smallRuminants),
                  subtitle: 'Sheep ${st.sheep} · Goats ${st.goats}',
                  icon: Icons.groups_outlined,
                  accent: AppColors.teal,
                ),
                MetricCard(
                  label: s.seedBalance,
                  value: '${st.seedBalanceKg.toStringAsFixed(1)} kg',
                  subtitle: 'Received − Distributed',
                  icon: Icons.spa_outlined,
                  accent: AppColors.greenColor,
                ),
                MetricCard(
                  label: s.emptyTroughs,
                  value: '${st.troughEmpty}',
                  subtitle:
                      'Repair: ${st.troughRepair} · Fill: ${st.waterFillPct?.toStringAsFixed(0) ?? '-'}%',
                  icon: Icons.water_drop_outlined,
                  accent: AppColors.waterColor,
                ),
              ],
            ),

            if (alerts.isNotEmpty) ...[
              const SizedBox(height: 16),
              SectionHeader(title: s.criticalAlerts),
              ...alerts.map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onOpenReport(r),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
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
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (r.isCritical) StatusBadge.critical(),
                                if (r.needsDataReview) ...[
                                  const SizedBox(width: 6),
                                  StatusBadge.review(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Dry gap: ${r.dryGap.toStringAsFixed(1)} MT · Green gap: ${r.greenGap.toStringAsFixed(1)} MT · Empty troughs: ${r.troughsEmpty}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (r.needsDataReview) ...[
                              const SizedBox(height: 4),
                              Text(
                                r.reviewIssues.first,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF6D28D9),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _HeroChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
