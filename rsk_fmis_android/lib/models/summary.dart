import 'fodder_report.dart';
import 'village.dart';

class DashboardStats {
  final int assignedVillages;
  final int distinctRsks;
  final int submittedReports; // Submitted + Verified + Needs Revision
  final int verifiedReports;
  final int draftReports;
  final int pendingVillages;
  final int cattle;
  final int buffalo;
  final int sheep;
  final int goats;
  final double dryAvailableMt;
  final double dryRequiredMt;
  final double dryDeficitMt; // Sum of local deficits (does NOT net across villages!)
  final double greenAvailableMt;
  final double greenRequiredMt;
  final double greenDeficitMt; // Sum of local deficits
  final double expectedProductionMt;
  final double seedBalanceKg;
  final int troughTotal;
  final int troughWater;
  final int troughEmpty;
  final int troughRepair;
  final int deficitVillages;
  final int criticalVillages;
  final int reviewFlags;

  const DashboardStats({
    required this.assignedVillages,
    required this.distinctRsks,
    required this.submittedReports,
    required this.verifiedReports,
    required this.draftReports,
    required this.pendingVillages,
    required this.cattle,
    required this.buffalo,
    required this.sheep,
    required this.goats,
    required this.dryAvailableMt,
    required this.dryRequiredMt,
    required this.dryDeficitMt,
    required this.greenAvailableMt,
    required this.greenRequiredMt,
    required this.greenDeficitMt,
    required this.expectedProductionMt,
    required this.seedBalanceKg,
    required this.troughTotal,
    required this.troughWater,
    required this.troughEmpty,
    required this.troughRepair,
    required this.deficitVillages,
    required this.criticalVillages,
    required this.reviewFlags,
  });

  int get largeAnimals => cattle + buffalo;
  int get smallRuminants => sheep + goats;
  double get coveragePct =>
      assignedVillages == 0 ? 0 : (submittedReports / assignedVillages) * 100.0;
  double? get waterFillPct =>
      troughTotal == 0 ? null : (troughWater / troughTotal) * 100.0;

  static DashboardStats compute(
    List<Village> villages,
    List<FodderReport> reports,
  ) {
    final activeVillages = villages.where((v) => v.active).toList();
    final distinctRsks = activeVillages.map((v) => v.rskCode).toSet().length;

    int submitted = 0, verified = 0, drafts = 0;
    int cattle = 0, buffalo = 0, sheep = 0, goats = 0;
    double dryAvail = 0, dryReq = 0, dryDef = 0;
    double greenAvail = 0, greenReq = 0, greenDef = 0;
    double expected = 0, seedBal = 0;
    int tTotal = 0, tWater = 0, tEmpty = 0, tRepair = 0;
    int defVillages = 0, critVillages = 0, revFlags = 0;

    final countedVillageIds = <int>{};

    for (final r in reports) {
      if (r.status == ReportStatus.draft) {
        drafts++;
        continue;
      }
      submitted++;
      countedVillageIds.add(r.villageId);
      if (r.status == ReportStatus.verified) verified++;
      cattle += r.cattle;
      buffalo += r.buffalo;
      sheep += r.sheep;
      goats += r.goats;
      dryAvail += r.dryAvailable;
      dryReq += r.dryRequired;
      dryDef += r.dryDeficit;
      greenAvail += r.greenAvailable;
      greenReq += r.greenRequired;
      greenDef += r.greenDeficit;
      expected += r.expectedProductionMt;
      seedBal += r.seedBalanceKg;
      tTotal += r.troughTotal;
      tWater += r.troughWater;
      tEmpty += r.troughsEmpty;
      tRepair += r.troughRepair;
      if (r.hasDeficit) defVillages++;
      if (r.isCritical) critVillages++;
      if (r.needsDataReview) revFlags++;
    }

    final pending = activeVillages
        .where((v) => v.id != null && !countedVillageIds.contains(v.id))
        .length;

    return DashboardStats(
      assignedVillages: activeVillages.length,
      distinctRsks: distinctRsks,
      submittedReports: submitted,
      verifiedReports: verified,
      draftReports: drafts,
      pendingVillages: pending,
      cattle: cattle,
      buffalo: buffalo,
      sheep: sheep,
      goats: goats,
      dryAvailableMt: dryAvail,
      dryRequiredMt: dryReq,
      dryDeficitMt: dryDef,
      greenAvailableMt: greenAvail,
      greenRequiredMt: greenReq,
      greenDeficitMt: greenDef,
      expectedProductionMt: expected,
      seedBalanceKg: seedBal,
      troughTotal: tTotal,
      troughWater: tWater,
      troughEmpty: tEmpty,
      troughRepair: tRepair,
      deficitVillages: defVillages,
      criticalVillages: critVillages,
      reviewFlags: revFlags,
    );
  }
}

class MandalSummaryRow {
  final String mandal;
  final int assignedVillages;
  final int reportedVillages;
  final int distinctRsks;
  final int totalLivestock;
  final double dryAvailableMt;
  final double dryRequiredMt;
  final double dryDeficitMt;
  final double greenAvailableMt;
  final double greenRequiredMt;
  final double greenDeficitMt;
  final double expectedProductionMt;
  final double seedBalanceKg;
  final int troughTotal;
  final int troughFilled;
  final int troughEmpty;
  final int troughRepair;
  final int deficitVillages;
  final int reviewFlags;

  const MandalSummaryRow({
    required this.mandal,
    required this.assignedVillages,
    required this.reportedVillages,
    required this.distinctRsks,
    required this.totalLivestock,
    required this.dryAvailableMt,
    required this.dryRequiredMt,
    required this.dryDeficitMt,
    required this.greenAvailableMt,
    required this.greenRequiredMt,
    required this.greenDeficitMt,
    required this.expectedProductionMt,
    required this.seedBalanceKg,
    required this.troughTotal,
    required this.troughFilled,
    required this.troughEmpty,
    required this.troughRepair,
    required this.deficitVillages,
    required this.reviewFlags,
  });

  static List<MandalSummaryRow> computeAll(
    List<Village> villages,
    List<FodderReport> reports,
  ) {
    final mandals = villages.where((v) => v.active).map((v) => v.mandal).toSet().toList()
      ..sort();
    return mandals.map((mandal) {
      final mv = villages.where((v) => v.active && v.mandal == mandal).toList();
      final mr = reports
          .where((r) => r.mandal == mandal && r.status != ReportStatus.draft)
          .toList();
      final st = DashboardStats.compute(mv, mr);
      return MandalSummaryRow(
        mandal: mandal,
        assignedVillages: mv.length,
        reportedVillages: mr.length,
        distinctRsks: st.distinctRsks,
        totalLivestock: st.largeAnimals + st.smallRuminants,
        dryAvailableMt: st.dryAvailableMt,
        dryRequiredMt: st.dryRequiredMt,
        dryDeficitMt: st.dryDeficitMt,
        greenAvailableMt: st.greenAvailableMt,
        greenRequiredMt: st.greenRequiredMt,
        greenDeficitMt: st.greenDeficitMt,
        expectedProductionMt: st.expectedProductionMt,
        seedBalanceKg: st.seedBalanceKg,
        troughTotal: st.troughTotal,
        troughFilled: st.troughWater,
        troughEmpty: st.troughEmpty,
        troughRepair: st.troughRepair,
        deficitVillages: st.deficitVillages,
        reviewFlags: st.reviewFlags,
      );
    }).toList();
  }
}
