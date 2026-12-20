import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/fodder_report.dart';
import '../theme/app_theme.dart';

/// Top brand header bar matching the official SSS District reference mockups.
class BrandedTopBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? trailing;
  final bool showBack;
  final String? title;
  final String? rightTagline;

  const BrandedTopBar({
    super.key,
    this.trailing,
    this.showBack = false,
    this.title,
    this.rightTagline,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 0,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
        ),
        child: SafeArea(
          bottom: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 62),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  if (showBack)
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: AppColors.navy),
                    ),
                  Semantics(
                    image: true,
                    label: 'Sri Sathya Sai District logo',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.asset(
                        'assets/images/sss_district_logo.jpg',
                        height: 40,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.agriculture_rounded,
                          color: AppColors.navy,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: title != null
                        ? Text(
                            title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                              letterSpacing: -0.2,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  if (rightTagline != null && trailing == null)
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Text(
                          rightTagline!,
                          textAlign: TextAlign.right,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.navy,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                  ?trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Official Government of Andhra Pradesh bottom footer bar.
class ApGovtFooterBar extends StatelessWidget {
  final String subtitle;
  const ApGovtFooterBar({
    super.key,
    this.subtitle = 'FODDER  |  LIVESTOCK  |  RESILIENCE',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppColors.navy,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/ap_govt_logo.png',
                fit: BoxFit.contain,
                semanticLabel: 'Government of Andhra Pradesh emblem',
                errorBuilder: (_, _, _) => const Icon(
                  Icons.account_balance,
                  color: AppColors.navy,
                  size: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Government of Andhra Pradesh',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'Sri Sathya Sai District Administration',
                  style: TextStyle(color: AppColors.onDarkMuted, fontSize: 11),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.orangeOnDark,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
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

class PilotBanner extends StatelessWidget {
  final String text;
  const PilotBanner({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.warnBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
        border: Border.all(color: AppColors.warnBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 17, color: AppColors.warn),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.warn,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.fg,
    required this.bg,
    this.icon,
  });

  factory StatusBadge.forReportStatus(ReportStatus status) {
    switch (status) {
      case ReportStatus.verified:
        return const StatusBadge(
          label: 'VERIFIED',
          fg: AppColors.ok,
          bg: AppColors.okBg,
          icon: Icons.verified_rounded,
        );
      case ReportStatus.submitted:
        return const StatusBadge(
          label: 'SUBMITTED',
          fg: AppColors.info,
          bg: AppColors.infoBg,
          icon: Icons.task_alt_rounded,
        );
      case ReportStatus.needsRevision:
        return const StatusBadge(
          label: 'REVISION',
          fg: AppColors.warn,
          bg: AppColors.warnBg,
          icon: Icons.edit_note_rounded,
        );
      case ReportStatus.draft:
        return const StatusBadge(
          label: 'DRAFT',
          fg: AppColors.textSecondary,
          bg: AppColors.unitBg,
          icon: Icons.drafts_outlined,
        );
    }
  }

  factory StatusBadge.critical() => const StatusBadge(
        label: 'CRITICAL <50%',
        fg: AppColors.critical,
        bg: AppColors.criticalBg,
        icon: Icons.warning_amber_rounded,
      );

  factory StatusBadge.deficit() => const StatusBadge(
        label: 'DEFICIT',
        fg: AppColors.warn,
        bg: AppColors.warnBg,
        icon: Icons.trending_down_rounded,
      );

  factory StatusBadge.review() => const StatusBadge(
        label: 'REVIEW',
        fg: AppColors.review,
        bg: AppColors.reviewBg,
        icon: Icons.rule_rounded,
      );

  factory StatusBadge.ok() => const StatusBadge(
        label: 'ADEQUATE',
        fg: AppColors.ok,
        bg: AppColors.okBg,
        icon: Icons.check_circle_outline_rounded,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: fg,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 3-up soft tinted status snapshot card with clean semantics (no double announcement).
class StatusSnapshotCard extends StatelessWidget {
  final String title;
  final String count;
  final String pillLabel;
  final IconData icon;
  final Color fg;
  final Color bg;
  final Color border;
  final VoidCallback? onTap;

  const StatusSnapshotCard({
    super.key,
    required this.title,
    required this.count,
    required this.pillLabel,
    required this.icon,
    required this.fg,
    required this.bg,
    required this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      excludeSemantics: true,
      label: '$title: $count, $pillLabel',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
          child: Container(
            constraints: const BoxConstraints(minHeight: 88),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: fg, size: 20),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        count,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: fg,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    pillLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: fg,
                      letterSpacing: 0.25,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bold quick action tile with contrast-verified white text & >= 48dp hit area.
class QuickActionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const QuickActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppTheme.radiusControl),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Accessible icon-labeled numeric input with integrated right-hand unit badge.
/// Uses `readOnly` (instead of `enabled: false`) when locked so text stays WCAG AA readable outdoors.
class UnitInputField extends StatelessWidget {
  final String label;
  final String unit;
  final IconData icon;
  final TextEditingController controller;
  final bool isInt;
  final bool requiredField;
  final bool enabled;
  final TextInputAction textInputAction;

  const UnitInputField({
    super.key,
    required this.label,
    required this.unit,
    required this.icon,
    required this.controller,
    this.isInt = false,
    this.requiredField = false,
    this.enabled = true,
    this.textInputAction = TextInputAction.next,
  });

  @override
  Widget build(BuildContext context) {
    final a11yLabel = '$label ($unit)${requiredField ? ", required" : ""}'
        '${!enabled ? ", read only" : ""}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              Icon(icon, size: 15, color: AppColors.navy),
              const SizedBox(width: 5),
              Expanded(
                child: RichText(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                    children: [
                      TextSpan(text: label),
                      if (requiredField)
                        const TextSpan(
                          text: ' *',
                          style: TextStyle(color: AppColors.critical),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: a11yLabel,
          textField: true,
          child: TextFormField(
            controller: controller,
            readOnly: !enabled,
            textInputAction: textInputAction,
            keyboardType: TextInputType.numberWithOptions(decimal: !isInt),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                isInt ? RegExp(r'[0-9]') : RegExp(r'[0-9.]'),
              ),
            ],
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: enabled ? AppColors.surface : AppColors.unitBg,
              contentPadding: const EdgeInsets.only(left: 12, top: 12, bottom: 12),
              suffixIcon: Container(
                margin: const EdgeInsets.all(4),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: AppColors.unitBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                alignment: Alignment.center,
                constraints: const BoxConstraints(minWidth: 42),
                child: Text(
                  unit,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              suffixIconConstraints: const BoxConstraints(minHeight: 34),
            ),
            validator: (val) {
              final t = (val ?? '').trim();
              if (t.isEmpty) return 'Enter 0 or a number';
              final parsed = isInt ? int.tryParse(t) : double.tryParse(t);
              if (parsed == null || parsed < 0) return 'Enter 0 or higher';
              return null;
            },
          ),
        ),
      ],
    );
  }
}

/// Horizontal 4-step workflow stepper with WCAG-safe inactive contrast & TalkBack summary.
class WorkflowStepper extends StatelessWidget {
  final ReportStatus status;
  const WorkflowStepper({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('Draft', Icons.edit_note_rounded),
      ('Submitted', Icons.upload_file_rounded),
      (status == ReportStatus.needsRevision ? 'Revision' : 'Review', Icons.rule_rounded),
      ('Verified', Icons.verified_rounded),
    ];

    int activeIdx = 0;
    if (status == ReportStatus.submitted) activeIdx = 1;
    if (status == ReportStatus.needsRevision) activeIdx = 2;
    if (status == ReportStatus.verified) activeIdx = 3;

    return Semantics(
      excludeSemantics: true,
      label: 'Workflow status: step ${activeIdx + 1} of 4, ${steps[activeIdx].$1}',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            final leftIdx = i ~/ 2;
            final completed = leftIdx < activeIdx;
            return Expanded(
              child: Container(
                height: 2.5,
                margin: const EdgeInsets.only(top: 11),
                color: completed
                    ? (status == ReportStatus.verified
                        ? AppColors.ok
                        : AppColors.orangeTab)
                    : AppColors.borderInput,
              ),
            );
          }
          final idx = i ~/ 2;
          final done = idx <= activeIdx;
          final isWarnStep =
              status == ReportStatus.needsRevision && idx == 2;
          final fill = !done
              ? AppColors.unitBg
              : (status == ReportStatus.verified
                  ? AppColors.ok
                  : (isWarnStep ? AppColors.warn : AppColors.orangeAction));
          final iconColor = done ? Colors.white : AppColors.textSecondary;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  border: done
                      ? null
                      : Border.all(color: AppColors.borderInput, width: 1.2),
                ),
                child: Icon(
                  done && idx < activeIdx
                      ? Icons.check_rounded
                      : steps[idx].$2,
                  color: iconColor,
                  size: 13.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                steps[idx].$1,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: idx == activeIdx ? FontWeight.w800 : FontWeight.w600,
                  color: done ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String? subtitle;
  final IconData icon;
  final Color accent;
  final Color? tint;

  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    required this.icon,
    this.accent = AppColors.navy,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint ?? AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusControl),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.4,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionHeader({super.key, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.navy,
                letterSpacing: 0.6,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.infoBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.navy),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 16),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
