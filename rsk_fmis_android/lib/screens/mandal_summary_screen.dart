import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MandalSummaryScreen extends StatelessWidget {
  final AppState state;
  final void Function(String mandal) onOpenMandalReports;

  const MandalSummaryScreen({
    super.key,
    required this.state,
    required this.onOpenMandalReports,
  });

  @override
  Widget build(BuildContext context) {
    final s = state.s;
    final user = state.currentUser!;

    if (user.isField) {
      final villages = state.villages;
      return Scaffold(
        appBar: BrandedTopBar(title: s.navVillages, rightTagline: user.rskCode),
        body: villages.isEmpty
            ? const EmptyState(
                icon: Icons.location_off_outlined,
                title: 'No villages mapped',
                message: 'Contact the District Admin to map villages to this RSK.',
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: villages.length,
                itemBuilder: (_, i) {
                  final v = villages[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.infoBg,
                          child: Icon(Icons.location_on, color: AppColors.teal),
                        ),
                        title: Text(v.village, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${v.gp} · ${v.rskName}\nMandal: ${v.mandal}'),
                        isThreeLine: true,
                      ),
                    ),
                  );
                },
              ),
      );
    }

    final rows = state.mandalSummaries;
    return Scaffold(
      appBar: BrandedTopBar(title: s.navMandals, rightTagline: state.period),
      body: rows.isEmpty
          ? EmptyState(
              icon: Icons.map_outlined,
              title: 'No mandal data yet',
              message: user.isAdmin
                  ? 'Add villages or import the RSK Master CSV in More to view mandal summaries.'
                  : 'Contact the District Admin to load official RSK village mappings.',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: rows.length,
              itemBuilder: (_, i) {
                final m = rows[i];
                final pct = m.assignedVillages == 0
                    ? 0.0
                    : (m.reportedVillages / m.assignedVillages) * 100.0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onOpenMandalReports(m.mandal),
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
                                        m.mandal,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.navy,
                                        ),
                                      ),
                                      Text(
                                        '${m.reportedVillages}/${m.assignedVillages} villages · ${m.distinctRsks} RSKs · ${pct.toStringAsFixed(0)}%',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (m.deficitVillages > 0) ...[
                                  StatusBadge(
                                    label: '${m.deficitVillages} DEFICIT',
                                    fg: AppColors.warn,
                                    bg: AppColors.warnBg,
                                  ),
                                ],
                                if (m.reviewFlags > 0) ...[
                                  const SizedBox(width: 6),
                                  StatusBadge(
                                    label: '${m.reviewFlags} REVIEW',
                                    fg: AppColors.review,
                                    bg: AppColors.reviewBg,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: (pct / 100).clamp(0, 1),
                                minHeight: 6,
                                backgroundColor: const Color(0xFFE8EEF3),
                                valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 14,
                              runSpacing: 6,
                              children: [
                                _StatChip(s.dryDeficit, '${m.dryDeficitMt.toStringAsFixed(1)} MT',
                                    m.dryDeficitMt > 0 ? AppColors.critical : AppColors.ok),
                                _StatChip(s.greenDeficit, '${m.greenDeficitMt.toStringAsFixed(1)} MT',
                                    m.greenDeficitMt > 0 ? AppColors.critical : AppColors.ok),
                                _StatChip('Expected future', '${m.expectedProductionMt.toStringAsFixed(1)} MT',
                                    AppColors.teal),
                                _StatChip(s.seedBalance, '${m.seedBalanceKg.toStringAsFixed(0)} kg',
                                    AppColors.navy),
                                _StatChip(s.emptyTroughs, '${m.troughEmpty}',
                                    m.troughEmpty > 0 ? AppColors.warn : AppColors.ok),
                                _StatChip(s.repairTroughs, '${m.troughRepair}', AppColors.textPrimary),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatChip(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        children: [
          TextSpan(text: '$label: '),
          TextSpan(
            text: value,
            style: TextStyle(fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}
