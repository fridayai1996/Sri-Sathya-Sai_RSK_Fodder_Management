import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/password_hasher.dart';
import '../models/fodder_report.dart';
import '../models/village.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ReportFormScreen extends StatefulWidget {
  final AppState state;
  final Village? initialVillage;
  final FodderReport? existingReport;

  const ReportFormScreen({
    super.key,
    required this.state,
    this.initialVillage,
    this.existingReport,
  });

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late List<Village> _villages;
  Village? _selectedVillage;
  late String _period;
  FodderReport? _loadedExisting;
  bool _saving = false;

  // Identity
  final _vaaCtrl = TextEditingController();
  final _vahaCtrl = TextEditingController();

  // Livestock (ints)
  final _cattleCtrl = TextEditingController(text: '0');
  final _buffaloCtrl = TextEditingController(text: '0');
  final _sheepCtrl = TextEditingController(text: '0');
  final _goatsCtrl = TextEditingController(text: '0');

  // Fodder (MT, decimals)
  final _dryAvailCtrl = TextEditingController(text: '0');
  final _greenAvailCtrl = TextEditingController(text: '0');
  final _dryReqCtrl = TextEditingController(text: '0');
  final _greenReqCtrl = TextEditingController(text: '0');

  // Cultivation (future production)
  final _indFarmersCtrl = TextEditingController(text: '0');
  final _indAcresCtrl = TextEditingController(text: '0');
  final _indExpCtrl = TextEditingController(text: '0');
  final _commAcresCtrl = TextEditingController(text: '0');
  final _commExpCtrl = TextEditingController(text: '0');
  final _tankPropCtrl = TextEditingController(text: '0');
  final _tankSownCtrl = TextEditingController(text: '0');
  final _tankExpCtrl = TextEditingController(text: '0');

  // Seed
  String _seedVariety = FodderReport.seedVarieties.first;
  final _seedRecCtrl = TextEditingController(text: '0');
  final _seedDistCtrl = TextEditingController(text: '0');
  final _seedAddCtrl = TextEditingController(text: '0');
  final _farmersSeedCtrl = TextEditingController(text: '0');

  // Water troughs
  final _troughTotalCtrl = TextEditingController(text: '0');
  final _troughWaterCtrl = TextEditingController(text: '0');
  final _troughRepairCtrl = TextEditingController(text: '0');
  final _troughAddCtrl = TextEditingController(text: '0');
  bool _waterShortage = false;

  // Drought & Remarks
  String _droughtMeasure = FodderReport.droughtMeasureOptions.first;
  final _immFodderCtrl = TextEditingController(text: '0');
  final _remarksCtrl = TextEditingController();

  List<TextEditingController> get _allControllers => [
        _vaaCtrl,
        _vahaCtrl,
        _cattleCtrl,
        _buffaloCtrl,
        _sheepCtrl,
        _goatsCtrl,
        _dryAvailCtrl,
        _greenAvailCtrl,
        _dryReqCtrl,
        _greenReqCtrl,
        _indFarmersCtrl,
        _indAcresCtrl,
        _indExpCtrl,
        _commAcresCtrl,
        _commExpCtrl,
        _tankPropCtrl,
        _tankSownCtrl,
        _tankExpCtrl,
        _seedRecCtrl,
        _seedDistCtrl,
        _seedAddCtrl,
        _farmersSeedCtrl,
        _troughTotalCtrl,
        _troughWaterCtrl,
        _troughRepairCtrl,
        _troughAddCtrl,
        _immFodderCtrl,
        _remarksCtrl,
      ];

  @override
  void initState() {
    super.initState();
    _villages = widget.state.villages.where((v) => v.active).toList();
    _period = widget.existingReport?.period ?? widget.state.period;
    if (widget.existingReport != null) {
      _selectedVillage = _villages.firstWhere(
        (v) => v.id == widget.existingReport!.villageId,
        orElse: () => _villages.first,
      );
      _applyReport(widget.existingReport!);
    } else if (widget.initialVillage != null) {
      _selectedVillage = widget.initialVillage;
      _checkExistingForSelection();
    } else if (_villages.isNotEmpty) {
      _selectedVillage = _villages.first;
      _checkExistingForSelection();
    }
    for (final c in _allControllers) {
      c.addListener(_onChanged);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _allControllers) {
      c.removeListener(_onChanged);
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _checkExistingForSelection() async {
    final v = _selectedVillage;
    if (v == null || v.id == null) return;
    final found =
        await widget.state.database.getReportForVillagePeriod(v.id!, _period);
    if (!mounted) return;
    setState(() {
      _loadedExisting = found;
      if (found != null) _applyReport(found);
    });
  }

  void _applyReport(FodderReport r) {
    _loadedExisting = r;
    _vaaCtrl.text = r.vaaName;
    _vahaCtrl.text = r.vahaName;
    _cattleCtrl.text = '${r.cattle}';
    _buffaloCtrl.text = '${r.buffalo}';
    _sheepCtrl.text = '${r.sheep}';
    _goatsCtrl.text = '${r.goats}';
    _dryAvailCtrl.text = _fmt(r.dryAvailable);
    _greenAvailCtrl.text = _fmt(r.greenAvailable);
    _dryReqCtrl.text = _fmt(r.dryRequired);
    _greenReqCtrl.text = _fmt(r.greenRequired);
    _indFarmersCtrl.text = '${r.indFarmers}';
    _indAcresCtrl.text = _fmt(r.indAcres);
    _indExpCtrl.text = _fmt(r.indExpectedMt);
    _commAcresCtrl.text = _fmt(r.commAcres);
    _commExpCtrl.text = _fmt(r.commExpectedMt);
    _tankPropCtrl.text = _fmt(r.tankProposedAcres);
    _tankSownCtrl.text = _fmt(r.tankSownAcres);
    _tankExpCtrl.text = _fmt(r.tankExpectedMt);
    _seedVariety = FodderReport.seedVarieties.contains(r.seedVariety)
        ? r.seedVariety
        : FodderReport.seedVarieties.first;
    _seedRecCtrl.text = _fmt(r.seedReceivedKg);
    _seedDistCtrl.text = _fmt(r.seedDistributedKg);
    _seedAddCtrl.text = _fmt(r.seedAdditionalKg);
    _farmersSeedCtrl.text = '${r.farmersGivenSeed}';
    _troughTotalCtrl.text = '${r.troughTotal}';
    _troughWaterCtrl.text = '${r.troughWater}';
    _troughRepairCtrl.text = '${r.troughRepair}';
    _troughAddCtrl.text = '${r.troughAdditional}';
    _waterShortage = r.waterShortage;
    _droughtMeasure = FodderReport.droughtMeasureOptions.contains(r.droughtMeasures)
        ? r.droughtMeasures
        : FodderReport.droughtMeasureOptions.first;
    _immFodderCtrl.text = _fmt(r.immediateFodderNeededMt);
    _remarksCtrl.text = r.remarks;
  }

  String _fmt(double v) =>
      v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;
  int _i(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  FodderReport _buildDraft(ReportStatus status) {
    final v = _selectedVillage!;
    return FodderReport(
      id: _loadedExisting?.id,
      clientUuid: _loadedExisting?.clientUuid ?? PasswordHasher.generateUuid(),
      villageId: v.id!,
      period: _period,
      mandal: v.mandal,
      rskCode: v.rskCode,
      rskName: v.rskName,
      gp: v.gp,
      village: v.village,
      vaaName: _vaaCtrl.text.trim(),
      vahaName: _vahaCtrl.text.trim(),
      cattle: _i(_cattleCtrl),
      buffalo: _i(_buffaloCtrl),
      sheep: _i(_sheepCtrl),
      goats: _i(_goatsCtrl),
      dryAvailable: _d(_dryAvailCtrl),
      greenAvailable: _d(_greenAvailCtrl),
      dryRequired: _d(_dryReqCtrl),
      greenRequired: _d(_greenReqCtrl),
      indFarmers: _i(_indFarmersCtrl),
      indAcres: _d(_indAcresCtrl),
      indExpectedMt: _d(_indExpCtrl),
      commAcres: _d(_commAcresCtrl),
      commExpectedMt: _d(_commExpCtrl),
      tankProposedAcres: _d(_tankPropCtrl),
      tankSownAcres: _d(_tankSownCtrl),
      tankExpectedMt: _d(_tankExpCtrl),
      seedVariety: _seedVariety,
      seedReceivedKg: _d(_seedRecCtrl),
      seedDistributedKg: _d(_seedDistCtrl),
      seedAdditionalKg: _d(_seedAddCtrl),
      farmersGivenSeed: _i(_farmersSeedCtrl),
      troughTotal: _i(_troughTotalCtrl),
      troughWater: _i(_troughWaterCtrl),
      troughRepair: _i(_troughRepairCtrl),
      troughAdditional: _i(_troughAddCtrl),
      waterShortage: _waterShortage,
      droughtMeasures: _droughtMeasure,
      immediateFodderNeededMt: _d(_immFodderCtrl),
      remarks: _remarksCtrl.text.trim(),
      status: status,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
  }

  bool get _lockedForField =>
      (_loadedExisting?.isVerified ?? false) && widget.state.currentUser!.isField;

  Future<void> _save(ReportStatus status) async {
    if (_selectedVillage == null) return;
    if (status == ReportStatus.submitted &&
        !(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Review highlighted fields and enter valid values before submitting.'),
        ),
      );
      return;
    }
    final report = _buildDraft(status);
    if (status == ReportStatus.submitted && report.needsDataReview) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Submit with review warnings?'),
          content: Text(
            'Data checks flagged:\n\n'
            '${report.reviewIssues.map((e) => '• $e').join('\n')}\n\n'
            'You can fix these values now or submit for Mandal verification.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Fix values'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit with warnings'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    setState(() => _saving = true);
    try {
      await widget.state.saveReport(report);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == ReportStatus.draft
                  ? 'Draft saved for ${report.village}'
                  : 'Report submitted for ${report.village}',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.state.s.saveReportError)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickPeriod() async {
    final now = DateTime.now();
    final periods = List.generate(12, (i) {
      final dt = DateTime(now.year, now.month - i, 1);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
    });
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                widget.state.s.reportingMonth,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            ...periods.map(
              (p) => ListTile(
                title: Text(p, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: p == _period
                    ? const Icon(Icons.check_rounded, color: AppColors.orangeAction)
                    : null,
                onTap: () => Navigator.pop(ctx, p),
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && picked != _period) {
      setState(() => _period = picked);
      await _checkExistingForSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state.s;
    final user = widget.state.currentUser!;
    if (_villages.isEmpty) {
      return Scaffold(
        appBar: BrandedTopBar(showBack: true, title: s.editReport),
        body: const EmptyState(
          icon: Icons.location_off_outlined,
          title: 'No assigned villages',
          message: 'Ask the District Admin to add or import official RSK village mappings.',
        ),
      );
    }

    final live = _buildDraft(_loadedExisting?.status ?? ReportStatus.draft);

    return Scaffold(
      appBar: BrandedTopBar(
        showBack: true,
        rightTagline: s.tagline,
        trailing: _loadedExisting != null
            ? StatusBadge.forReportStatus(_loadedExisting!.status)
            : null,
      ),
      body: Column(
        children: [
          // Live sticky gap & flag bar with semantic-grouped dark tokens
          Container(
            width: double.infinity,
            color: AppColors.navy,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                _LivePill(
                  'DRY GAP',
                  '${live.dryGap.toStringAsFixed(1)} MT',
                  live.dryGap < 0 ? AppColors.criticalOnDark : AppColors.okOnDark,
                ),
                _LivePill(
                  'GREEN GAP',
                  '${live.greenGap.toStringAsFixed(1)} MT',
                  live.greenGap < 0 ? AppColors.criticalOnDark : AppColors.okOnDark,
                ),
                _LivePill(
                  'EMPTY',
                  live.troughsEmpty > 0 ? '${live.troughsEmpty} empty' : '0 ok',
                  live.troughsEmpty > 0 ? AppColors.warnOnDark : AppColors.okOnDark,
                ),
                _LivePill(
                  'FLAG',
                  live.isCritical
                      ? 'CRITICAL'
                      : (live.needsDataReview ? 'REVIEW' : live.deficitFlag),
                  live.isCritical
                      ? AppColors.criticalOnDark
                      : (live.needsDataReview || live.hasDeficit
                          ? AppColors.warnOnDark
                          : AppColors.okOnDark),
                ),
              ],
            ),
          ),

          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                children: [
                  // Page Title matching Image 3
                  Text(
                    s.editReport,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: AppColors.navy,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.formSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Light blue Village + Calendar context pill matching Image 3
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.infoBorder),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.eco_rounded,
                            color: AppColors.navy,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedVillage?.rskCode ?? '',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                              Text(
                                _selectedVillage == null
                                    ? ''
                                    : '${_selectedVillage!.village} · ${_selectedVillage!.mandal}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Semantics(
                          button: !_lockedForField,
                          excludeSemantics: true,
                          label: 'Change reporting month, currently $_period',
                          child: InkWell(
                            onTap: _lockedForField ? null : _pickPeriod,
                            borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(AppTheme.radiusChip),
                                  border: Border.all(color: AppColors.infoBorder),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 16,
                                      color: AppColors.navy,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _period,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.navy,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  if (_lockedForField) ...[
                    const PilotBanner(
                      text: 'This report is verified and locked for Field officers. Contact the Mandal verifier to reopen.',
                    ),
                    const SizedBox(height: 10),
                  ],

                  if (live.needsDataReview) ...[
                    Semantics(
                      container: true,
                      liveRegion: true,
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: AppColors.reviewBg,
                          borderRadius: BorderRadius.circular(AppTheme.radiusControl),
                          border: Border.all(color: AppColors.review.withValues(alpha: 0.45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.rule_rounded, size: 16, color: AppColors.review),
                                SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Data check warnings',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.review,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ...live.reviewIssues.map(
                              (msg) => Text(
                                '• $msg',
                                style: const TextStyle(fontSize: 12, color: AppColors.review),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Section A: Identity
                  _SectionCard(
                    title: s.secA,
                    icon: Icons.badge_outlined,
                    children: [
                      DropdownButtonFormField<Village>(
                        initialValue: _selectedVillage,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Village *'),
                        items: _villages
                            .map((v) => DropdownMenuItem(
                                  value: v,
                                  child: Text(
                                    '${v.village} (${v.rskCode} · ${v.mandal})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: _lockedForField
                            ? null
                            : (v) {
                                if (v != null) {
                                  setState(() => _selectedVillage = v);
                                  _checkExistingForSelection();
                                }
                              },
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _textField('VAA name', _vaaCtrl, requiredField: true),
                        _textField('VAHA name', _vahaCtrl, requiredField: true),
                      ),
                    ],
                  ),

                  // Section B: Livestock
                  _SectionCard(
                    title: s.secB,
                    icon: Icons.pets_rounded,
                    children: [
                      _TwoCol(
                        UnitInputField(
                          label: 'Cattle',
                          unit: 'head',
                          icon: Icons.pets_rounded,
                          controller: _cattleCtrl,
                          isInt: true,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Buffaloes',
                          unit: 'head',
                          icon: Icons.pets_outlined,
                          controller: _buffaloCtrl,
                          isInt: true,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: 'Sheep',
                          unit: 'head',
                          icon: Icons.groups_rounded,
                          controller: _sheepCtrl,
                          isInt: true,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Goats',
                          unit: 'head',
                          icon: Icons.groups_outlined,
                          controller: _goatsCtrl,
                          isInt: true,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                    ],
                  ),

                  // Section C: Fodder (30-day physical stock — kept separate!)
                  _SectionCard(
                    title: s.secC,
                    icon: Icons.grass_rounded,
                    subtitle: 'Keep Dry and Green fodder separate. Physical stock available now.',
                    children: [
                      _TwoCol(
                        UnitInputField(
                          label: s.dryAvailable,
                          unit: 'MT',
                          icon: Icons.inventory_2_outlined,
                          controller: _dryAvailCtrl,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: s.dryRequired,
                          unit: 'MT',
                          icon: Icons.scale_outlined,
                          controller: _dryReqCtrl,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: s.greenAvailable,
                          unit: 'MT',
                          icon: Icons.eco_outlined,
                          controller: _greenAvailCtrl,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: s.greenRequired,
                          unit: 'MT',
                          icon: Icons.scale_rounded,
                          controller: _greenReqCtrl,
                          requiredField: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                    ],
                  ),

                  // Section D: Cultivation (future production)
                  _SectionCard(
                    title: s.secD,
                    icon: Icons.timeline_rounded,
                    subtitle:
                        'Excluded from current stock (${live.expectedProductionMt.toStringAsFixed(1)} MT total expected).',
                    children: [
                      _TwoCol(
                        UnitInputField(
                          label: 'Individual farmers',
                          unit: 'no.',
                          icon: Icons.person_outline_rounded,
                          controller: _indFarmersCtrl,
                          isInt: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Individual area',
                          unit: 'ac',
                          icon: Icons.square_foot_rounded,
                          controller: _indAcresCtrl,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      UnitInputField(
                        label: 'Expected individual production',
                        unit: 'MT',
                        icon: Icons.trending_up_rounded,
                        controller: _indExpCtrl,
                        enabled: !_lockedForField,
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: 'Community area',
                          unit: 'ac',
                          icon: Icons.landscape_outlined,
                          controller: _commAcresCtrl,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Expected community',
                          unit: 'MT',
                          icon: Icons.trending_up_rounded,
                          controller: _commExpCtrl,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: 'Proposed tank-bed',
                          unit: 'ac',
                          icon: Icons.water_outlined,
                          controller: _tankPropCtrl,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Tank-bed sown',
                          unit: 'ac',
                          icon: Icons.check_box_outlined,
                          controller: _tankSownCtrl,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      UnitInputField(
                        label: 'Expected tank-bed production',
                        unit: 'MT',
                        icon: Icons.trending_up_rounded,
                        controller: _tankExpCtrl,
                        enabled: !_lockedForField,
                      ),
                    ],
                  ),

                  // Section E: Seed
                  _SectionCard(
                    title: s.secE,
                    icon: Icons.spa_outlined,
                    subtitle:
                        'Balance: ${live.seedBalanceKg.toStringAsFixed(1)} kg. Counts only — do not enter farmer names or phone numbers.',
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _seedVariety,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Seed variety required'),
                        items: FodderReport.seedVarieties
                            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                            .toList(),
                        onChanged: _lockedForField
                            ? null
                            : (v) {
                                if (v != null) setState(() => _seedVariety = v);
                              },
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: 'Seed received',
                          unit: 'kg',
                          icon: Icons.call_received_rounded,
                          controller: _seedRecCtrl,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Distributed',
                          unit: 'kg',
                          icon: Icons.call_made_rounded,
                          controller: _seedDistCtrl,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: 'Additional req.',
                          unit: 'kg',
                          icon: Icons.add_box_outlined,
                          controller: _seedAddCtrl,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Farmers given seed',
                          unit: 'no.',
                          icon: Icons.people_outline_rounded,
                          controller: _farmersSeedCtrl,
                          isInt: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                    ],
                  ),

                  // Section F: Water Troughs
                  _SectionCard(
                    title: s.secF,
                    icon: Icons.water_drop_outlined,
                    subtitle:
                        'Empty: ${live.troughsEmpty} · Fill rate: ${live.waterFillPct?.toStringAsFixed(0) ?? '-'}%',
                    children: [
                      _TwoCol(
                        UnitInputField(
                          label: 'Total troughs',
                          unit: 'no.',
                          icon: Icons.water_drop_outlined,
                          controller: _troughTotalCtrl,
                          isInt: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'With water',
                          unit: 'no.',
                          icon: Icons.water_drop_rounded,
                          controller: _troughWaterCtrl,
                          isInt: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        UnitInputField(
                          label: s.repairTroughs,
                          unit: 'no.',
                          icon: Icons.build_outlined,
                          controller: _troughRepairCtrl,
                          isInt: true,
                          enabled: !_lockedForField,
                        ),
                        UnitInputField(
                          label: 'Additional req.',
                          unit: 'no.',
                          icon: Icons.add_circle_outline,
                          controller: _troughAddCtrl,
                          isInt: true,
                          enabled: !_lockedForField,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Livestock drinking water shortage',
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                        subtitle: const Text(
                          'Turn on when tankers or alternate sources are needed.',
                          style: TextStyle(fontSize: 11.5),
                        ),
                        value: _waterShortage,
                        onChanged: _lockedForField
                            ? null
                            : (v) => setState(() => _waterShortage = v),
                      ),
                    ],
                  ),

                  // Section G: Drought & Remarks
                  _SectionCard(
                    title: s.secG,
                    icon: Icons.wb_sunny_outlined,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _droughtMeasure,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Drought / El Niño measures taken'),
                        items: FodderReport.droughtMeasureOptions
                            .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                            .toList(),
                        onChanged: _lockedForField
                            ? null
                            : (v) {
                                if (v != null) setState(() => _droughtMeasure = v);
                              },
                      ),
                      const SizedBox(height: 10),
                      UnitInputField(
                        label: 'Additional fodder needed immediately',
                        unit: 'MT',
                        icon: Icons.local_shipping_outlined,
                        controller: _immFodderCtrl,
                        enabled: !_lockedForField,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _remarksCtrl,
                        readOnly: _lockedForField,
                        maxLines: 3,
                        maxLength: 500,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          labelText: 'Remarks / urgent issues (optional)',
                          hintText: 'e.g. Co-5 cuttings needed for 4 acres',
                          filled: true,
                          fillColor: _lockedForField ? AppColors.unitBg : AppColors.surface,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Sticky bold Orange CTA bar matching Image 3
          if (!_lockedForField)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.borderSubtle)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _save(ReportStatus.draft),
                        child: Text(
                          s.saveDraft,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 5,
                      child: ElevatedButton(
                        onPressed: _saving ? null : () => _save(ReportStatus.submitted),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                  semanticsLabel: 'Saving report',
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      user.canVerify && (_loadedExisting?.isVerified ?? false)
                                          ? s.updateReport
                                          : s.submitReport,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.arrow_forward_rounded, size: 18),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _textField(String label, TextEditingController ctrl, {bool requiredField = false}) {
    return TextFormField(
      controller: ctrl,
      readOnly: _lockedForField,
      textInputAction: TextInputAction.next,
      style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: requiredField ? '$label *' : label,
        filled: true,
        fillColor: _lockedForField ? AppColors.unitBg : AppColors.surface,
      ),
      validator: requiredField
          ? (v) => (v == null || v.trim().isEmpty) ? 'This field is required' : null
          : null,
    );
  }
}

class _LivePill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _LivePill(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MergeSemantics(
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.onDarkMuted,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String? subtitle;
  final List<Widget> children;
  const _SectionCard({
    required this.title,
    required this.icon,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.infoBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 17, color: AppColors.navy),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                ],
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 5),
                Text(
                  subtitle!,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _TwoCol extends StatelessWidget {
  final Widget left;
  final Widget right;
  const _TwoCol(this.left, this.right);

  @override
  Widget build(BuildContext context) {
    final scaled = MediaQuery.textScalerOf(context).scale(14) > 18;
    return LayoutBuilder(
      builder: (ctx, constraints) {
        if (constraints.maxWidth < 320 || scaled) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              left,
              const SizedBox(height: 10),
              right,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 10),
            Expanded(child: right),
          ],
        );
      },
    );
  }
}
