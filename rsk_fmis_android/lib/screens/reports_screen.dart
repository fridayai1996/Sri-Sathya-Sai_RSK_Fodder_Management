import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../models/fodder_report.dart';
import '../models/village.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ReportsScreen extends StatefulWidget {
  final AppState state;
  final String? initialFilter;
  final String? initialMandal;
  final VoidCallback onClearExternalFilters;
  final VoidCallback onNewReport;
  final void Function(FodderReport report) onOpenReport;
  final void Function(Village village) onStartVillageReport;

  const ReportsScreen({
    super.key,
    required this.state,
    this.initialFilter,
    this.initialMandal,
    required this.onClearExternalFilters,
    required this.onNewReport,
    required this.onOpenReport,
    required this.onStartVillageReport,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _searchCtrl = TextEditingController();
  String _filter = 'All';

  static const _filters = [
    'All',
    'Alerts',
    'Adequate',
    'Submitted',
    'Verified',
    'Draft',
    'Pending',
    'Deficit',
    'Critical',
    'Review',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialFilter != null) _filter = widget.initialFilter!;
  }

  @override
  void didUpdateWidget(covariant ReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFilter != null &&
        widget.initialFilter != oldWidget.initialFilter) {
      _filter = widget.initialFilter!;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _clearAllFilters() {
    _searchCtrl.clear();
    widget.onClearExternalFilters();
    setState(() => _filter = 'All');
  }

  Future<void> _confirmVerify(FodderReport r) async {
    final s = widget.state.s;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Verify ${r.village}?'),
        content: Text(
          'This locks the ${r.period} report so field officers cannot edit it.'
          '${r.needsDataReview ? '\n\nData checks flagged ${s.issueCount(r.reviewIssues.length)}. Review them before verifying.' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.ok),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.verifyReport),
          ),
        ],
      ),
    );
    if (ok == true && r.id != null) {
      await widget.state.verifyReport(r.id!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${r.village} verified')),
        );
      }
    }
  }

  Future<void> _promptReturn(FodderReport r) async {
    final s = widget.state.s;
    final ctrl = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Return ${r.village} for revision?'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Correction needed',
            hintText: 'Recheck troughs with water vs total count',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Return report'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (note != null && r.id != null) {
      await widget.state.returnReport(r.id!, note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${r.village} returned for revision')),
        );
      }
    }
  }

  String _chipLabel(String key) {
    final s = widget.state.s;
    switch (key) {
      case 'Alerts':
        return s.alerts;
      case 'Adequate':
        return s.adequate;
      case 'Submitted':
        return s.submitted;
      case 'Verified':
        return s.verified;
      case 'Draft':
        return s.draft;
      case 'Pending':
        return s.pending;
      case 'Deficit':
        return s.deficitVillages;
      case 'Critical':
        return s.criticalShortages;
      case 'Review':
        return s.reviewFlags;
      default:
        return s.allReports;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final user = widget.state.currentUser!;
    final query = _searchCtrl.text.trim().toLowerCase();
    final mandalLock = widget.initialMandal;
    final hasSearchOrMandal = query.isNotEmpty || mandalLock != null;

    bool matchSearch(String mandal, String rsk, String village, String gp) {
      if (mandalLock != null && mandal != mandalLock) return false;
      if (query.isEmpty) return true;
      return mandal.toLowerCase().contains(query) ||
          rsk.toLowerCase().contains(query) ||
          village.toLowerCase().contains(query) ||
          gp.toLowerCase().contains(query);
    }

    final pendingList = widget.state.pendingVillages
        .where((v) => matchSearch(v.mandal, v.rskCode, v.village, v.gp))
        .toList();

    final reportList = widget.state.reports.where((r) {
      if (!matchSearch(r.mandal, r.rskCode, r.village, r.gp)) return false;
      switch (_filter) {
        case 'Alerts':
          return r.status != ReportStatus.draft &&
              (r.isCritical ||
                  r.needsDataReview ||
                  r.status == ReportStatus.needsRevision);
        case 'Adequate':
          return r.status != ReportStatus.draft && !r.hasDeficit;
        case 'Submitted':
          return r.status == ReportStatus.submitted;
        case 'Verified':
          return r.status == ReportStatus.verified;
        case 'Draft':
          return r.status == ReportStatus.draft;
        case 'Deficit':
          return r.status != ReportStatus.draft && r.hasDeficit;
        case 'Critical':
          return r.status != ReportStatus.draft && r.isCritical;
        case 'Review':
          return r.status != ReportStatus.draft && r.needsDataReview;
        case 'Pending':
          return false;
        default:
          return true;
      }
    }).toList();

    final isPendingTab = _filter == 'Pending';

    return Scaffold(
      appBar: BrandedTopBar(
        title: s.navReports,
        rightTagline: widget.state.period,
        trailing: IconButton(
          tooltip: s.newReport,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: widget.onNewReport,
          icon: const Icon(Icons.add_circle_rounded, color: AppColors.orangeAction, size: 28),
        ),
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            child: Column(
              children: [
                if (mandalLock != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    color: AppColors.infoBg,
                    child: Row(
                      children: [
                        const Icon(Icons.filter_alt_rounded, size: 15, color: AppColors.navy),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Filtered by mandal: $mandalLock',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          onPressed: widget.onClearExternalFilters,
                          child: Text(s.clearFilter),
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    _SegmentTab(
                      label: '${s.allReports} (${widget.state.reports.length})',
                      icon: Icons.assignment_rounded,
                      active: !isPendingTab,
                      onTap: () => setState(() => _filter = 'All'),
                    ),
                    _SegmentTab(
                      label: '${s.pending} (${widget.state.pendingVillages.length})',
                      icon: Icons.pending_actions_rounded,
                      active: isPendingTab,
                      onTap: () => setState(() => _filter = 'Pending'),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                  child: Column(
                    children: [
                      TextField(
                        controller: _searchCtrl,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: s.searchHint,
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: _searchCtrl.text.isNotEmpty
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () => setState(() => _searchCtrl.clear()),
                                )
                              : null,
                          isDense: true,
                        ),
                      ),
                      if (!isPendingTab) ...[
                        const SizedBox(height: 8),
                        // Flexible-height horizontal scroll row (>= 48dp touch height, scales with Telugu)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _filters.map((f) {
                              final selected = _filter == f;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: 48),
                                  child: ChoiceChip(
                                    label: Text(_chipLabel(f)),
                                    selected: selected,
                                    onSelected: (_) => setState(() => _filter = f),
                                    materialTapTargetSize: MaterialTapTargetSize.padded,
                                    selectedColor: AppColors.navy,
                                    backgroundColor: AppColors.unitBg,
                                    labelStyle: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: selected ? Colors.white : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: isPendingTab
                ? (pendingList.isEmpty
                    ? EmptyState(
                        icon: hasSearchOrMandal
                            ? Icons.search_off_rounded
                            : Icons.check_circle_outline_rounded,
                        title: hasSearchOrMandal
                            ? 'No matching pending villages'
                            : 'All villages reported',
                        message: hasSearchOrMandal
                            ? 'No pending villages match "${_searchCtrl.text.trim().isNotEmpty ? _searchCtrl.text.trim() : mandalLock}".'
                            : 'Every active village has submitted for ${widget.state.period}.',
                        action: hasSearchOrMandal
                            ? OutlinedButton(
                                onPressed: _clearAllFilters,
                                child: Text(s.clearFilter),
                              )
                            : null,
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                        itemCount: pendingList.length,
                        itemBuilder: (_, i) {
                          final v = pendingList[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: AppColors.orangeSoft,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.location_on_rounded,
                                        color: AppColors.orangeAction,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            v.village,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.navy,
                                            ),
                                          ),
                                          Text(
                                            '${v.mandal} · ${v.rskCode} · ${v.gp}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(48, 48),
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                      ),
                                      onPressed: () => widget.onStartVillageReport(v),
                                      child: Text(s.startReport),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ))
                : (reportList.isEmpty
                    ? EmptyState(
                        icon: Icons.assignment_outlined,
                        title: 'No matching reports',
                        message: hasSearchOrMandal || _filter != 'All'
                            ? 'No reports match the current filter. Clear filters or start a new report.'
                            : 'No village reports saved for ${widget.state.period} yet.',
                        action: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (hasSearchOrMandal || _filter != 'All')
                              OutlinedButton(
                                onPressed: _clearAllFilters,
                                child: Text(s.clearFilter),
                              ),
                            ElevatedButton.icon(
                              onPressed: widget.onNewReport,
                              icon: const Icon(Icons.add_rounded),
                              label: Text(s.newReport),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                        itemCount: reportList.length,
                        itemBuilder: (_, i) {
                          final r = reportList[i];
                          final accentColor = r.isVerified
                              ? AppColors.ok
                              : (r.isCritical
                                  ? AppColors.critical
                                  : (r.needsDataReview
                                      ? AppColors.review
                                      : AppColors.orangeTab));

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => widget.onOpenReport(r),
                                child: Container(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      left: BorderSide(color: accentColor, width: 4.5),
                                    ),
                                  ),
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  r.rskCode,
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.textSecondary,
                                                    letterSpacing: 0.4,
                                                  ),
                                                ),
                                                Text(
                                                  r.village,
                                                  style: const TextStyle(
                                                    fontSize: 15.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.navy,
                                                  ),
                                                ),
                                                Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.location_on_outlined,
                                                      size: 13,
                                                      color: AppColors.textSecondary,
                                                    ),
                                                    const SizedBox(width: 2),
                                                    Expanded(
                                                      child: Text(
                                                        '${r.mandal} · ${r.gp}',
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                        style: const TextStyle(
                                                          fontSize: 12,
                                                          color: AppColors.textSecondary,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          StatusBadge.forReportStatus(r.status),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      WorkflowStepper(status: r.status),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          if (r.isCritical) StatusBadge.critical(),
                                          if (!r.isCritical && r.hasDeficit)
                                            StatusBadge.deficit(),
                                          if (!r.hasDeficit) StatusBadge.ok(),
                                          if (r.needsDataReview) StatusBadge.review(),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                                        ),
                                        child: Row(
                                          children: [
                                            _MiniStat(
                                              s.dryGap,
                                              '${r.dryGap.toStringAsFixed(1)} MT',
                                              r.dryGap < 0 ? AppColors.critical : AppColors.ok,
                                              isAlert: r.dryGap < 0,
                                            ),
                                            _MiniStat(
                                              s.greenGap,
                                              '${r.greenGap.toStringAsFixed(1)} MT',
                                              r.greenGap < 0 ? AppColors.critical : AppColors.ok,
                                              isAlert: r.greenGap < 0,
                                            ),
                                            _MiniStat(
                                              s.emptyTroughs,
                                              '${r.troughsEmpty}',
                                              r.troughsEmpty > 0 ? AppColors.warn : AppColors.ok,
                                              isAlert: r.troughsEmpty > 0,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (r.reviewNote.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.all(9),
                                          decoration: BoxDecoration(
                                            color: AppColors.warnBg,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(color: AppColors.warnBorder),
                                          ),
                                          child: Text(
                                            'Revision note: ${r.reviewNote}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.warn,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (user.canVerify &&
                                          r.status != ReportStatus.verified &&
                                          r.status != ReportStatus.draft) ...[
                                        const SizedBox(height: 10),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: Wrap(
                                            alignment: WrapAlignment.end,
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: [
                                              OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  minimumSize: const Size(48, 48),
                                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                                ),
                                                onPressed: () => _promptReturn(r),
                                                icon: const Icon(Icons.undo_rounded, size: 17),
                                                label: Text(s.returnForRevision),
                                              ),
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: AppColors.ok,
                                                  minimumSize: const Size(48, 48),
                                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                                ),
                                                onPressed: () => _confirmVerify(r),
                                                icon: const Icon(Icons.verified_rounded, size: 17),
                                                label: Text(s.verifyReport),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      )),
          ),
        ],
      ),
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        excludeSemantics: true,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: active ? AppColors.orangeTab : AppColors.borderSubtle,
                    width: active ? 3 : 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: active ? AppColors.orangeAction : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        color: active ? AppColors.orangeAction : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final bool isAlert;
  const _MiniStat(this.label, this.value, this.color, {this.isAlert = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
          ),
          Row(
            children: [
              if (isAlert) ...[
                Icon(Icons.priority_high_rounded, size: 12, color: color),
                const SizedBox(width: 1),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
