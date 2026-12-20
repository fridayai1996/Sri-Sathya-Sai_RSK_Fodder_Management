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
    if (widget.initialFilter != null && widget.initialFilter != oldWidget.initialFilter) {
      _filter = widget.initialFilter!;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmVerify(FodderReport r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify Report'),
        content: Text(
          'Verify ${r.village} (${r.period})? Once verified, Field users cannot edit it.'
          '${r.needsDataReview ? '\n\nWarning: Data check flagged ${r.reviewIssues.length} issue(s).' : ''}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Verify')),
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
    final ctrl = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Return for Revision'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason / correction needed',
            hintText: 'e.g., Recheck troughs with water vs total count',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('Return'),
          ),
        ],
      ),
    );
    if (note != null && r.id != null) {
      await widget.state.returnReport(r.id!, note);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${r.village} returned for revision')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final user = widget.state.currentUser!;
    final query = _searchCtrl.text.trim().toLowerCase();
    final mandalLock = widget.initialMandal;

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

    return Scaffold(
      appBar: AppBar(
        title: Text('${s.navReports} · ${widget.state.period}'),
        actions: [
          if (mandalLock != null)
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: widget.onClearExternalFilters,
              icon: const Icon(Icons.close, size: 16),
              label: Text(mandalLock),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search village, GP, RSK code, or mandal...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () => setState(() => _searchCtrl.clear()),
                          )
                        : null,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final f = _filters[i];
                      final selected = _filter == f;
                      return ChoiceChip(
                        label: Text(f),
                        selected: selected,
                        onSelected: (_) => setState(() => _filter = f),
                        visualDensity: VisualDensity.compact,
                        selectedColor: AppColors.navy,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : AppColors.textPrimary,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: (_filter == 'Pending')
                ? (pendingList.isEmpty
                    ? const EmptyState(
                        icon: Icons.check_circle_outline,
                        title: 'No pending villages',
                        message: 'Every active village matching your filter has submitted for this month.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        itemCount: pendingList.length,
                        itemBuilder: (_, i) {
                          final v = pendingList[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: ListTile(
                                title: Text(
                                  v.village,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                subtitle: Text('${v.mandal} · ${v.rskCode} · ${v.gp}'),
                                trailing: ElevatedButton.icon(
                                  onPressed: () => widget.onStartVillageReport(v),
                                  icon: const Icon(Icons.edit_note, size: 16),
                                  label: const Text('Start'),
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
                        message: 'Try clearing filters or create a new village fodder report.',
                        action: ElevatedButton.icon(
                          onPressed: widget.onNewReport,
                          icon: const Icon(Icons.add),
                          label: Text(s.newReport),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        itemCount: reportList.length,
                        itemBuilder: (_, i) {
                          final r = reportList[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Card(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => widget.onOpenReport(r),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  r.village,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.textPrimary,
                                                  ),
                                                ),
                                                Text(
                                                  '${r.mandal} · ${r.rskCode} · ${r.gp}',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: AppColors.textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          StatusBadge.forReportStatus(r.status),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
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
                                      Row(
                                        children: [
                                          _MiniStat('Dry gap', '${r.dryGap.toStringAsFixed(1)} MT',
                                              r.dryGap < 0 ? AppColors.critical : AppColors.ok),
                                          _MiniStat('Green gap', '${r.greenGap.toStringAsFixed(1)} MT',
                                              r.greenGap < 0 ? AppColors.critical : AppColors.ok),
                                          _MiniStat('Empty troughs', '${r.troughsEmpty}',
                                              r.troughsEmpty > 0 ? AppColors.warn : AppColors.ok),
                                        ],
                                      ),
                                      if (r.reviewNote.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: AppColors.warnBg,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            'Revision note: ${r.reviewNote}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.warn,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (user.canVerify &&
                                          r.status != ReportStatus.verified &&
                                          r.status != ReportStatus.draft) ...[
                                        const SizedBox(height: 10),
                                        const Divider(height: 1),
                                        const SizedBox(height: 8),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () => _promptReturn(r),
                                              icon: const Icon(Icons.undo, size: 16),
                                              label: Text(s.returnForRevision),
                                            ),
                                            const SizedBox(width: 8),
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppColors.ok,
                                                minimumSize: const Size(0, 36),
                                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                              ),
                                              onPressed: () => _confirmVerify(r),
                                              icon: const Icon(Icons.verified, size: 16),
                                              label: Text(s.verifyReport),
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
                      )),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
