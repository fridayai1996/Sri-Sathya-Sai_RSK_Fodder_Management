import 'dart:math' as math;

/// Exact report lifecycle matching Flask prototype + offline draft & revision loop.
enum ReportStatus {
  draft('Draft'),
  submitted('Submitted'),
  verified('Verified'),
  needsRevision('Needs Revision');

  const ReportStatus(this.label);
  final String label;

  static ReportStatus fromLabel(String value) {
    return ReportStatus.values.firstWhere(
      (s) => s.label == value,
      orElse: () => ReportStatus.submitted,
    );
  }
}

/// Complete 37-question Sri Sathya Sai District RSK Fodder Management report
/// (union of all Excel `FORM QUESTIONS` and Flask `app.py` fields).
class FodderReport {
  final int? id;
  final String clientUuid;
  final int villageId;
  final String period; // YYYY-MM

  // Joined village metadata (read convenience)
  final String mandal;
  final String rskCode;
  final String rskName;
  final String gp;
  final String village;

  // Section A: Identity
  final String vaaName;
  final String vahaName;

  // Section B: Livestock (integers)
  final int cattle;
  final int buffalo;
  final int sheep;
  final int goats;

  // Section C: Fodder (30-day physical stock, MT — dry & green kept separate!)
  final double dryAvailable;
  final double greenAvailable;
  final double dryRequired;
  final double greenRequired;

  // Section D: Cultivation (expected future production — excluded from stock!)
  final int indFarmers;
  final double indAcres;
  final double indExpectedMt;
  final double commAcres;
  final double commExpectedMt;
  final double tankProposedAcres;
  final double tankSownAcres;
  final double tankExpectedMt;

  // Section E: Seed
  final String seedVariety;
  final double seedReceivedKg;
  final double seedDistributedKg;
  final double seedAdditionalKg;
  final int farmersGivenSeed;

  // Section F: Water troughs
  final int troughTotal;
  final int troughWater;
  final int troughRepair;
  final int troughAdditional;
  final bool waterShortage;

  // Section G: Drought & Remarks
  final String droughtMeasures;
  final double immediateFodderNeededMt;
  final String remarks;

  // Workflow metadata
  final ReportStatus status;
  final String syncStatus; // local_only | pending_sync | synced
  final String reviewNote;
  final int? createdBy;
  final String? verifiedBy;
  final String? verifiedAt;
  final String updatedAt;

  const FodderReport({
    this.id,
    required this.clientUuid,
    required this.villageId,
    required this.period,
    this.mandal = '',
    this.rskCode = '',
    this.rskName = '',
    this.gp = '',
    this.village = '',
    this.vaaName = '',
    this.vahaName = '',
    this.cattle = 0,
    this.buffalo = 0,
    this.sheep = 0,
    this.goats = 0,
    this.dryAvailable = 0,
    this.greenAvailable = 0,
    this.dryRequired = 0,
    this.greenRequired = 0,
    this.indFarmers = 0,
    this.indAcres = 0,
    this.indExpectedMt = 0,
    this.commAcres = 0,
    this.commExpectedMt = 0,
    this.tankProposedAcres = 0,
    this.tankSownAcres = 0,
    this.tankExpectedMt = 0,
    this.seedVariety = 'SSG (Sweet Sudan Grass)',
    this.seedReceivedKg = 0,
    this.seedDistributedKg = 0,
    this.seedAdditionalKg = 0,
    this.farmersGivenSeed = 0,
    this.troughTotal = 0,
    this.troughWater = 0,
    this.troughRepair = 0,
    this.troughAdditional = 0,
    this.waterShortage = false,
    this.droughtMeasures = 'None required',
    this.immediateFodderNeededMt = 0,
    this.remarks = '',
    this.status = ReportStatus.submitted,
    this.syncStatus = 'local_only',
    this.reviewNote = '',
    this.createdBy,
    this.verifiedBy,
    this.verifiedAt,
    required this.updatedAt,
  });

  static const seedVarieties = [
    'SSG (Sweet Sudan Grass)',
    'Co-4 / Hybrid Napier',
    'Sorghum (Jowar Fodder)',
    'Maize Fodder',
    'Stylo / Legume',
    'Cowpea',
    'Other (specify in remarks)',
  ];

  static const droughtMeasureOptions = [
    'None required',
    'Awareness / advisory issued',
    'Fodder seed distribution initiated',
    'Tank-bed / community sowing started',
    'Drinking water tanker / trough refill',
    'Emergency dry fodder transport requested',
    'Multiple measures in progress',
  ];

  // ---- Authoritative Excel & Flask calculations ----

  int get largeAnimals => cattle + buffalo;
  int get smallRuminants => sheep + goats;
  int get totalLivestock => largeAnimals + smallRuminants;

  /// Signed gap = available - required (negative = deficit, Flask convention)
  double get dryGap => dryAvailable - dryRequired;
  double get greenGap => greenAvailable - greenRequired;

  /// Excel `CALCULATED` sheet convention: non-negative deficit & surplus
  double get dryDeficit => math.max(0, dryRequired - dryAvailable);
  double get drySurplus => math.max(0, dryAvailable - dryRequired);
  double get greenDeficit => math.max(0, greenRequired - greenAvailable);
  double get greenSurplus => math.max(0, greenAvailable - greenRequired);

  /// Expected future production — MUST NOT be added to current physical stock.
  double get expectedProductionMt =>
      indExpectedMt + commExpectedMt + tankExpectedMt;

  double get seedBalanceKg => seedReceivedKg - seedDistributedKg;

  int get troughsEmpty => math.max(0, troughTotal - troughWater);

  /// Null when troughTotal == 0 (matches Excel formula)
  double? get waterFillPct =>
      troughTotal == 0 ? null : (troughWater / troughTotal) * 100.0;

  /// Excel `DEFICIT` flag
  bool get hasDeficit => dryDeficit > 0 || greenDeficit > 0;
  String get deficitFlag => hasDeficit ? 'DEFICIT' : 'OK';

  /// Flask preliminary critical shortage flag (<50% of 30-day requirement)
  bool get isCritical =>
      (dryRequired > 0 && dryAvailable < dryRequired / 2.0) ||
      (greenRequired > 0 && greenAvailable < greenRequired / 2.0);

  /// Exact Excel `CALCULATED!Z` Data Check (`REVIEW` vs `OK`)
  List<String> get reviewIssues {
    final issues = <String>[];
    if (troughWater > troughTotal) {
      issues.add('Troughs with water ($troughWater) exceed total ($troughTotal)');
    }
    if (troughRepair > troughTotal) {
      issues.add('Troughs needing repair ($troughRepair) exceed total ($troughTotal)');
    }
    if (seedDistributedKg > seedReceivedKg) {
      issues.add(
        'Seed distributed (${seedDistributedKg.toStringAsFixed(1)} kg) exceeds received (${seedReceivedKg.toStringAsFixed(1)} kg)',
      );
    }
    if (tankSownAcres > tankProposedAcres) {
      issues.add(
        'Tank-bed sown (${tankSownAcres.toStringAsFixed(1)} ac) exceeds proposed (${tankProposedAcres.toStringAsFixed(1)} ac)',
      );
    }
    return issues;
  }

  bool get needsDataReview => reviewIssues.isNotEmpty;
  String get dataCheckFlag => needsDataReview ? 'REVIEW' : 'OK';

  bool get isVerified => status == ReportStatus.verified;

  Map<String, Object?> toDbMap() => {
        if (id != null) 'id': id,
        'client_uuid': clientUuid,
        'village_id': villageId,
        'period': period,
        'vaa_name': vaaName,
        'vaha_name': vahaName,
        'cattle': cattle,
        'buffalo': buffalo,
        'sheep': sheep,
        'goats': goats,
        'dry_available': dryAvailable,
        'green_available': greenAvailable,
        'dry_required': dryRequired,
        'green_required': greenRequired,
        'ind_farmers': indFarmers,
        'ind_acres': indAcres,
        'ind_expected_mt': indExpectedMt,
        'comm_acres': commAcres,
        'comm_expected_mt': commExpectedMt,
        'tank_proposed_acres': tankProposedAcres,
        'tank_sown_acres': tankSownAcres,
        'tank_expected_mt': tankExpectedMt,
        'seed_variety': seedVariety,
        'seed_received_kg': seedReceivedKg,
        'seed_distributed_kg': seedDistributedKg,
        'seed_additional_kg': seedAdditionalKg,
        'farmers_given_seed': farmersGivenSeed,
        'trough_total': troughTotal,
        'trough_water': troughWater,
        'trough_repair': troughRepair,
        'trough_additional': troughAdditional,
        'water_shortage': waterShortage ? 1 : 0,
        'drought_measures': droughtMeasures,
        'immediate_fodder_needed_mt': immediateFodderNeededMt,
        'remarks': remarks,
        'status': status.label,
        'sync_status': syncStatus,
        'review_note': reviewNote,
        'created_by': createdBy,
        'verified_by': verifiedBy,
        'verified_at': verifiedAt,
        'updated_at': updatedAt,
      };

  factory FodderReport.fromMap(Map<String, Object?> m) {
    double asD(String k) => ((m[k] as num?) ?? 0).toDouble();
    int asI(String k) => ((m[k] as num?) ?? 0).toInt();
    return FodderReport(
      id: m['id'] as int?,
      clientUuid: (m['client_uuid'] as String?) ?? '',
      villageId: asI('village_id'),
      period: m['period'] as String,
      mandal: (m['mandal'] as String?) ?? '',
      rskCode: (m['rsk_code'] as String?) ?? '',
      rskName: (m['rsk_name'] as String?) ?? '',
      gp: (m['gp'] as String?) ?? '',
      village: (m['village'] as String?) ?? '',
      vaaName: (m['vaa_name'] as String?) ?? '',
      vahaName: (m['vaha_name'] as String?) ?? '',
      cattle: asI('cattle'),
      buffalo: asI('buffalo'),
      sheep: asI('sheep'),
      goats: asI('goats'),
      dryAvailable: asD('dry_available'),
      greenAvailable: asD('green_available'),
      dryRequired: asD('dry_required'),
      greenRequired: asD('green_required'),
      indFarmers: asI('ind_farmers'),
      indAcres: asD('ind_acres'),
      indExpectedMt: asD('ind_expected_mt'),
      commAcres: asD('comm_acres'),
      commExpectedMt: asD('comm_expected_mt'),
      tankProposedAcres: asD('tank_proposed_acres'),
      tankSownAcres: asD('tank_sown_acres'),
      tankExpectedMt: asD('tank_expected_mt'),
      seedVariety: (m['seed_variety'] as String?) ?? seedVarieties.first,
      seedReceivedKg: asD('seed_received_kg'),
      seedDistributedKg: asD('seed_distributed_kg'),
      seedAdditionalKg: asD('seed_additional_kg'),
      farmersGivenSeed: asI('farmers_given_seed'),
      troughTotal: asI('trough_total'),
      troughWater: asI('trough_water'),
      troughRepair: asI('trough_repair'),
      troughAdditional: asI('trough_additional'),
      waterShortage: asI('water_shortage') == 1,
      droughtMeasures:
          (m['drought_measures'] as String?) ?? droughtMeasureOptions.first,
      immediateFodderNeededMt: asD('immediate_fodder_needed_mt'),
      remarks: (m['remarks'] as String?) ?? '',
      status: ReportStatus.fromLabel((m['status'] as String?) ?? 'Submitted'),
      syncStatus: (m['sync_status'] as String?) ?? 'local_only',
      reviewNote: (m['review_note'] as String?) ?? '',
      createdBy: m['created_by'] as int?,
      verifiedBy: m['verified_by'] as String?,
      verifiedAt: m['verified_at'] as String?,
      updatedAt: (m['updated_at'] as String?) ?? '',
    );
  }
}
