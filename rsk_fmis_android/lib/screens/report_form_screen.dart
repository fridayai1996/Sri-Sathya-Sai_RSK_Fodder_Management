import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
      if (found != null) {
        _applyReport(found);
      }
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

  String _fmt(double v) => v == v.truncateToDouble() ? v.toInt().toString() : v.toString();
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
      updatedAt: DateTime.now().toIso8601String(),
    );
  }

  bool get _lockedForField =>
      (_loadedExisting?.isVerified ?? false) && widget.state.currentUser!.isField;

  Future<void> _save(ReportStatus status) async {
    if (_selectedVillage == null) return;
    if (status == ReportStatus.submitted && !(_formKey.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fix highlighted fields before submitting.')),
      );
      return;
    }
    final report = _buildDraft(status);
    if (status == ReportStatus.submitted && report.needsDataReview) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Data Review Warnings'),
          content: Text(
            'This report has Excel REVIEW check warnings:\n\n'
            '${report.reviewIssues.map((e) => '• $e').join('\n')}\n\n'
            'Submit anyway for mandal verification, or go back to correct?',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Fix Now')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit Flagged'),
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
                  ? 'Draft saved locally for ${report.village}'
                  : 'Report submitted for ${report.village}',
            ),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save: $e')),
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
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Select Reporting Month',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          ...periods.map(
            (p) => ListTile(
              title: Text(p),
              trailing: p == _period ? const Icon(Icons.check, color: AppColors.teal) : null,
              onTap: () => Navigator.pop(ctx, p),
            ),
          ),
        ],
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
        appBar: AppBar(title: Text(s.editReport)),
        body: const EmptyState(
          icon: Icons.location_off_outlined,
          title: 'No assigned villages',
          message: 'Ask the District Admin to add or import official RSK village master rows.',
        ),
      );
    }

    final live = _buildDraft(_loadedExisting?.status ?? ReportStatus.draft);

    return Scaffold(
      appBar: AppBar(
        title: Text(_loadedExisting == null ? s.newReport : s.editReport),
        actions: [
          if (_loadedExisting != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: StatusBadge.forReportStatus(_loadedExisting!.status)),
            ),
        ],
      ),
      body: Column(
        children: [
          // Live sticky calculated summary strip
          Container(
            width: double.infinity,
            color: AppColors.navyDark,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                _LivePill(
                  'Dry Gap',
                  '${live.dryGap.toStringAsFixed(1)} MT',
                  live.dryGap < 0 ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
                ),
                _LivePill(
                  'Green Gap',
                  '${live.greenGap.toStringAsFixed(1)} MT',
                  live.greenGap < 0 ? const Color(0xFFFCA5A5) : const Color(0xFF86EFAC),
                ),
                _LivePill(
                  'Empty',
                  '${live.troughsEmpty}',
                  live.troughsEmpty > 0 ? const Color(0xFFFDE68A) : const Color(0xFF86EFAC),
                ),
                _LivePill(
                  'Check',
                  live.isCritical
                      ? 'CRITICAL'
                      : (live.needsDataReview ? 'REVIEW' : live.deficitFlag),
                  live.isCritical
                      ? const Color(0xFFFCA5A5)
                      : (live.needsDataReview || live.hasDeficit
                          ? const Color(0xFFFDE68A)
                          : const Color(0xFF86EFAC)),
                ),
              ],
            ),
          ),

          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  if (_lockedForField) ...[
                    const PilotBanner(
                      text: 'This report is VERIFIED and locked for Field users. Contact Mandal verifier to reopen.',
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (live.needsDataReview) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FE),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF8B5CF6)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'REVIEW Check Warnings',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF5B21B6),
                            ),
                          ),
                          ...live.reviewIssues.map(
                            (msg) => Text(
                              '• $msg',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF5B21B6)),
                            ),
                          ),
                        ],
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
                      InkWell(
                        onTap: _lockedForField ? null : _pickPeriod,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: '${s.reportingMonth} *',
                            suffixIcon: const Icon(Icons.calendar_month, size: 18),
                          ),
                          child: Text(_period, style: const TextStyle(fontSize: 15)),
                        ),
                      ),
                      if (_selectedVillage != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Mandal: ${_selectedVillage!.mandal}  ·  RSK: ${_selectedVillage!.rskName}\nGP: ${_selectedVillage!.gp}  ·  Code: ${_selectedVillage!.rskCode}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      _TextRow(
                        label: 'VAA name *',
                        controller: _vaaCtrl,
                        requiredField: true,
                        enabled: !_lockedForField,
                      ),
                      const SizedBox(height: 10),
                      _TextRow(
                        label: 'VAHA name *',
                        controller: _vahaCtrl,
                        requiredField: true,
                        enabled: !_lockedForField,
                      ),
                    ],
                  ),

                  // Section B: Livestock
                  _SectionCard(
                    title: s.secB,
                    icon: Icons.pets,
                    children: [
                      _TwoCol(
                        _numField('Cattle (head)', _cattleCtrl, isInt: true),
                        _numField('Buffaloes (head)', _buffaloCtrl, isInt: true),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _numField('Sheep (head)', _sheepCtrl, isInt: true),
                        _numField('Goats (head)', _goatsCtrl, isInt: true),
                      ),
                    ],
                  ),

                  // Section C: Fodder (30-day physical stock)
                  _SectionCard(
                    title: s.secC,
                    icon: Icons.grass,
                    subtitle: 'Dry and Green kept separate. Enter physical stock available now.',
                    children: [
                      _TwoCol(
                        _numField('Dry available (MT)', _dryAvailCtrl),
                        _numField('Dry req. 30d (MT)', _dryReqCtrl),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _numField('Green available (MT)', _greenAvailCtrl),
                        _numField('Green req. 30d (MT)', _greenReqCtrl),
                      ),
                    ],
                  ),

                  // Section D: Cultivation (future production)
                  _SectionCard(
                    title: s.secD,
                    icon: Icons.eco_outlined,
                    subtitle:
                        'Expected production is excluded from current stock (${live.expectedProductionMt.toStringAsFixed(1)} MT total).',
                    children: [
                      _TwoCol(
                        _numField('Ind. farmers growing', _indFarmersCtrl, isInt: true),
                        _numField('Ind. area sown (ac)', _indAcresCtrl),
                      ),
                      const SizedBox(height: 10),
                      _numField('Expected individual production (MT)', _indExpCtrl),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _numField('Community area (ac)', _commAcresCtrl),
                        _numField('Community exp. (MT)', _commExpCtrl),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _numField('Tank-bed proposed (ac)', _tankPropCtrl),
                        _numField('Actually sown (ac)', _tankSownCtrl),
                      ),
                      const SizedBox(height: 10),
                      _numField('Expected tank-bed production (MT)', _tankExpCtrl),
                    ],
                  ),

                  // Section E: Seed
                  _SectionCard(
                    title: s.secE,
                    icon: Icons.spa_outlined,
                    subtitle:
                        'Calculated seed balance: ${live.seedBalanceKg.toStringAsFixed(1)} kg (no individual farmer names).',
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
                        _numField('Seed received (kg)', _seedRecCtrl),
                        _numField('Seed distributed (kg)', _seedDistCtrl),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _numField('Additional req. (kg)', _seedAddCtrl),
                        _numField('Farmers given seed', _farmersSeedCtrl, isInt: true),
                      ),
                    ],
                  ),

                  // Section F: Water Troughs
                  _SectionCard(
                    title: s.secF,
                    icon: Icons.water_drop_outlined,
                    subtitle:
                        'Empty troughs: ${live.troughsEmpty} · Fill rate: ${live.waterFillPct?.toStringAsFixed(0) ?? '-'}%',
                    children: [
                      _TwoCol(
                        _numField('Total troughs', _troughTotalCtrl, isInt: true),
                        _numField('Troughs with water', _troughWaterCtrl, isInt: true),
                      ),
                      const SizedBox(height: 10),
                      _TwoCol(
                        _numField('Needing repair', _troughRepairCtrl, isInt: true),
                        _numField('Additional required', _troughAddCtrl, isInt: true),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Livestock drinking water shortage?',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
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
                      _numField('Additional fodder needed immediately (MT)', _immFodderCtrl),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _remarksCtrl,
                        enabled: !_lockedForField,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Remarks / urgent issues (optional)',
                          hintText: 'Specify other seed variety or urgent requirements. Do NOT enter farmer phone numbers.',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Sticky bottom actions
          if (!_lockedForField)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => _save(ReportStatus.draft),
                        child: Text(s.saveDraft),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : () => _save(ReportStatus.submitted),
                        icon: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.check_circle_outline, size: 18),
                        label: Text(
                          user.canVerify && (_loadedExisting?.isVerified ?? false)
                              ? 'Update Report'
                              : s.submitReport,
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

  Widget _numField(String label, TextEditingController ctrl, {bool isInt = false}) {
    return TextFormField(
      controller: ctrl,
      enabled: !_lockedForField,
      keyboardType: TextInputType.numberWithOptions(decimal: !isInt),
      inputFormatters: [
        FilteringTextInputFormatter.allow(isInt ? RegExp(r'[0-9]') : RegExp(r'[0-9.]')),
      ],
      decoration: InputDecoration(labelText: label),
      validator: (val) {
        final t = (val ?? '').trim();
        if (t.isEmpty) return 'Required';
        final parsed = isInt ? int.tryParse(t) : double.tryParse(t);
        if (parsed == null || parsed < 0) return '≥ 0';
        return null;
      },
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
      child: Column(
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.white60)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: color),
          ),
        ],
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
                  Icon(icon, size: 18, color: AppColors.teal),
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
                const SizedBox(height: 4),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 10),
        Expanded(child: right),
      ],
    );
  }
}

class _TextRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool requiredField;
  final bool enabled;
  const _TextRow({
    required this.label,
    required this.controller,
    this.requiredField = false,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      decoration: InputDecoration(labelText: label),
      validator: requiredField
          ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
          : null,
    );
  }
}
