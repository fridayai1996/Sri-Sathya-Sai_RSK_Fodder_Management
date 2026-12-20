import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Displays Dry and Green 30-day fodder availability vs requirement SEPARATELY
/// (domain rule: green and dry quantities are never combined).
class FodderComparisonCard extends StatelessWidget {
  final String title;
  final String availLabel;
  final String reqLabel;
  final String deficitLabel;
  final double availableMt;
  final double requiredMt;
  final double localDeficitMt;
  final Color barColor;
  final Color bgTint;
  final IconData icon;

  const FodderComparisonCard({
    super.key,
    required this.title,
    required this.availLabel,
    required this.reqLabel,
    required this.deficitLabel,
    required this.availableMt,
    required this.requiredMt,
    required this.localDeficitMt,
    required this.barColor,
    required this.bgTint,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = math.max(1.0, math.max(availableMt, requiredMt));
    final availFrac = (availableMt / maxVal).clamp(0.0, 1.0);
    final reqFrac = (requiredMt / maxVal).clamp(0.0, 1.0);
    final pct = requiredMt == 0 ? 100.0 : (availableMt / requiredMt) * 100.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: bgTint,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 18, color: barColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pct < 50
                      ? AppColors.criticalBg
                      : (pct < 100 ? AppColors.warnBg : AppColors.okBg),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${pct.toStringAsFixed(0)}% met',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: pct < 50
                        ? AppColors.critical
                        : (pct < 100 ? AppColors.warn : AppColors.ok),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _BarRow(
            label: availLabel,
            value: '${availableMt.toStringAsFixed(1)} MT',
            fraction: availFrac,
            color: barColor,
          ),
          const SizedBox(height: 8),
          _BarRow(
            label: reqLabel,
            value: '${requiredMt.toStringAsFixed(1)} MT',
            fraction: reqFrac,
            color: AppColors.navy,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: localDeficitMt > 0 ? AppColors.warnBg : AppColors.okBg,
              borderRadius: BorderRadius.circular(AppTheme.radiusChip),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '$deficitLabel (sum of village deficits)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: localDeficitMt > 0 ? AppColors.warn : AppColors.ok,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${localDeficitMt.toStringAsFixed(1)} MT',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: localDeficitMt > 0 ? AppColors.critical : AppColors.ok,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  final String label;
  final String value;
  final double fraction;
  final Color color;

  const _BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 9,
            semanticsLabel: '$label $value',
            backgroundColor: AppColors.unitBg,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
