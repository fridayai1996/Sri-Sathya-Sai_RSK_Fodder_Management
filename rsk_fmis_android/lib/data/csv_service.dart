import '../models/fodder_report.dart';
import '../models/village.dart';

class CsvService {
  /// Exact 38-column `FORM RESPONSES` Excel order + calculated audit columns.
  static const List<String> reportHeaders = [
    'Submission timestamp',
    'Reporting month',
    'Mandal',
    'RSK code',
    'RSK name',
    'Gram Panchayat',
    'Village',
    'VAA name',
    'VAHA name',
    'Cattle (number)',
    'Buffaloes (number)',
    'Sheep (number)',
    'Goats (number)',
    'Dry fodder available',
    'Green fodder available',
    'Dry fodder required in 30 days',
    'Green fodder required in 30 days',
    'Individual farmers growing fodder',
    'Individual fodder area sown',
    'Expected individual fodder production',
    'Community fodder area sown',
    'Expected community production',
    'Tank-bed/community land proposed',
    'Area actually sown on proposed land',
    'Expected tank-bed production',
    'Seed variety required',
    'Seed received',
    'Seed distributed',
    'Additional seed required',
    'Farmers given seed',
    'Total livestock water troughs',
    'Troughs with water',
    'Troughs needing repair',
    'Additional troughs required',
    'Livestock drinking water shortage',
    'Drought/El Nino measures taken',
    'Additional fodder needed immediately',
    'Remarks / urgent issues',
    // Calculated & workflow audit columns
    'Dry deficit MT',
    'Green deficit MT',
    'Expected production MT',
    'Seed balance kg',
    'Troughs empty',
    'Water fill %',
    'Deficit flag',
    'Critical (<50%)',
    'Data check',
    'Status',
    'Verified by',
  ];

  static final _formulaStartRe = RegExp(r'^[=+\-@\t\r]');
  static final _numericRe = RegExp(r'^-?\d+(\.\d+)?$');

  static String escape(Object? v) {
    var s = (v ?? '').toString();
    // Neutralize spreadsheet formula injection on non-numeric strings (keeps valid negative numbers intact).
    if (v is String && _formulaStartRe.hasMatch(s) && !_numericRe.hasMatch(s)) {
      s = "'$s";
    }
    if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String exportReportsCsv(List<FodderReport> reports) {
    final buf = StringBuffer();
    buf.writeln(reportHeaders.map(escape).join(','));
    for (final r in reports) {
      final row = <Object?>[
        r.updatedAt,
        r.period,
        r.mandal,
        r.rskCode,
        r.rskName,
        r.gp,
        r.village,
        r.vaaName,
        r.vahaName,
        r.cattle,
        r.buffalo,
        r.sheep,
        r.goats,
        r.dryAvailable,
        r.greenAvailable,
        r.dryRequired,
        r.greenRequired,
        r.indFarmers,
        r.indAcres,
        r.indExpectedMt,
        r.commAcres,
        r.commExpectedMt,
        r.tankProposedAcres,
        r.tankSownAcres,
        r.tankExpectedMt,
        r.seedVariety,
        r.seedReceivedKg,
        r.seedDistributedKg,
        r.seedAdditionalKg,
        r.farmersGivenSeed,
        r.troughTotal,
        r.troughWater,
        r.troughRepair,
        r.troughAdditional,
        r.waterShortage ? 'Yes' : 'No',
        r.droughtMeasures,
        r.immediateFodderNeededMt,
        r.remarks,
        r.dryDeficit.toStringAsFixed(2),
        r.greenDeficit.toStringAsFixed(2),
        r.expectedProductionMt.toStringAsFixed(2),
        r.seedBalanceKg.toStringAsFixed(2),
        r.troughsEmpty,
        r.waterFillPct?.toStringAsFixed(1) ?? '',
        r.deficitFlag,
        r.isCritical ? 'YES' : 'NO',
        r.dataCheckFlag,
        r.status.label,
        r.verifiedBy ?? '',
      ];
      buf.writeln(row.map(escape).join(','));
    }
    return buf.toString();
  }

  /// Parses RSK MASTER CSV matching Excel headers:
  /// `RSK code, RSK name, Mandal, Gram Panchayat, Village, Active (Y/N)`
  static List<Village> parseRskMasterCsv(String csvContent) {
    final rows = parseCsvRows(csvContent);
    if (rows.isEmpty) return [];

    // Detect if first row is a header
    var startIdx = 0;
    final header = rows.first.map((c) => c.trim().toLowerCase()).toList();
    if (header.any((h) => h.contains('rsk') || h.contains('mandal'))) {
      startIdx = 1;
    }

    int idxOf(List<String> keys, int fallback) {
      if (startIdx == 0) return fallback;
      for (var i = 0; i < header.length; i++) {
        if (keys.any((k) => header[i].contains(k))) return i;
      }
      return fallback;
    }

    final codeI = idxOf(['rsk code', 'code'], 0);
    final nameI = idxOf(['rsk name', 'name'], 1);
    final mandalI = idxOf(['mandal'], 2);
    final gpI = idxOf(['gram panchayat', 'gp'], 3);
    final villageI = idxOf(['village'], 4);
    final activeI = idxOf(['active'], 5);

    final out = <Village>[];
    for (var i = startIdx; i < rows.length; i++) {
      final r = rows[i];
      String col(int idx) => (idx >= 0 && idx < r.length) ? r[idx].trim() : '';
      final code = col(codeI);
      final mandal = col(mandalI);
      final gp = col(gpI);
      final village = col(villageI);
      if (code.isEmpty || mandal.isEmpty || village.isEmpty) continue;
      final activeRaw = col(activeI).toUpperCase();
      final active = activeRaw.isEmpty || activeRaw == 'Y' || activeRaw == 'YES' || activeRaw == '1' || activeRaw == 'TRUE';
      out.add(Village(
        rskCode: code,
        rskName: col(nameI).isEmpty ? code : col(nameI),
        mandal: mandal,
        gp: gp.isEmpty ? village : gp,
        village: village,
        active: active,
      ));
    }
    return out;
  }

  /// RFC 4180-compliant minimal CSV parser handling quoted commas/newlines.
  static List<List<String>> parseCsvRows(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == ',') {
          row.add(field.toString());
          field.clear();
        } else if (ch == '\r') {
          if (i + 1 < input.length && input[i + 1] == '\n') i++;
          row.add(field.toString());
          field.clear();
          if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
          row = [];
        } else if (ch == '\n') {
          row.add(field.toString());
          field.clear();
          if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
          row = [];
        } else {
          field.write(ch);
        }
      }
    }
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
    }
    return rows;
  }
}
