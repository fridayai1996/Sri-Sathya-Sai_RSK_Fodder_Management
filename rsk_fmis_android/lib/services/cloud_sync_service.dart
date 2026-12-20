import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/fodder_report.dart';
import '../models/village.dart';
import 'update_service.dart';

class CloudConfig {
  final bool googleEnabled;
  final String? googleClientId;
  final bool pilotMode;

  const CloudConfig({
    this.googleEnabled = false,
    this.googleClientId,
    this.pilotMode = true,
  });
}

class SyncResult {
  final int pushed;
  final int pulledVillages;
  final int pulledReports;
  final String message;

  const SyncResult({
    this.pushed = 0,
    this.pulledVillages = 0,
    this.pulledReports = 0,
    required this.message,
  });
}

class CloudSyncService {
  static String _base(String url) {
    final trimmed = url.trim().isEmpty ? UpdateService.defaultServerUrl : url.trim();
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  static Future<CloudConfig> fetchConfig(String baseUrl) async {
    try {
      final res = await http
          .get(Uri.parse('${_base(baseUrl)}/api/config'))
          .timeout(const Duration(seconds: 7));
      if (res.statusCode != 200) return const CloudConfig();
      final d = jsonDecode(res.body) as Map<String, dynamic>;
      return CloudConfig(
        googleEnabled: d['google_enabled'] == true,
        googleClientId: d['google_client_id'] as String?,
        pilotMode: d['pilot_mode'] != false,
      );
    } catch (_) {
      return const CloudConfig();
    }
  }

  static Future<Map<String, dynamic>?> loginWithPassword({
    required String baseUrl,
    required String username,
    required String password,
  }) async {
    final res = await http
        .post(
          Uri.parse('${_base(baseUrl)}/api/auth/login'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> loginWithGoogleIdToken({
    required String baseUrl,
    required String idToken,
  }) async {
    final res = await http
        .post(
          Uri.parse('${_base(baseUrl)}/api/auth/google'),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({'id_token': idToken}),
        )
        .timeout(const Duration(seconds: 12));
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw StateError((body['error'] ?? 'Google sign-in failed').toString());
    }
    return body;
  }

  static Future<List<Village>> pullVillages({
    required String baseUrl,
    required String token,
  }) async {
    final res = await http.get(
      Uri.parse('${_base(baseUrl)}/api/villages'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw StateError('Unable to fetch villages (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = (data['villages'] as List?) ?? const [];
    return list
        .cast<Map<String, dynamic>>()
        .map((m) => Village(
              rskCode: (m['rsk_code'] ?? '').toString(),
              rskName: (m['rsk_name'] ?? '').toString(),
              mandal: (m['mandal'] ?? '').toString(),
              gp: (m['gp'] ?? '').toString(),
              village: (m['village'] ?? '').toString(),
              active: ((m['active'] as num?)?.toInt() ?? 1) == 1,
            ))
        .toList();
  }

  static Future<bool> pushReport({
    required String baseUrl,
    required String token,
    required FodderReport r,
  }) async {
    final res = await http
        .post(
          Uri.parse('${_base(baseUrl)}/api/reports'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'client_uuid': r.clientUuid,
            'rsk_code': r.rskCode,
            'village': r.village,
            'period': r.period,
            'vaa_name': r.vaaName,
            'vaha_name': r.vahaName,
            'cattle': r.cattle,
            'buffalo': r.buffalo,
            'sheep': r.sheep,
            'goats': r.goats,
            'dry_available': r.dryAvailable,
            'green_available': r.greenAvailable,
            'dry_required': r.dryRequired,
            'green_required': r.greenRequired,
            'ind_farmers': r.indFarmers,
            'ind_acres': r.indAcres,
            'ind_expected_mt': r.indExpectedMt,
            'comm_acres': r.commAcres,
            'comm_expected_mt': r.commExpectedMt,
            'tank_proposed_acres': r.tankProposedAcres,
            'tank_sown_acres': r.tankSownAcres,
            'tank_expected_mt': r.tankExpectedMt,
            'seed_variety': r.seedVariety,
            'seed_received_kg': r.seedReceivedKg,
            'seed_distributed_kg': r.seedDistributedKg,
            'seed_additional_kg': r.seedAdditionalKg,
            'farmers_given_seed': r.farmersGivenSeed,
            'trough_total': r.troughTotal,
            'trough_water': r.troughWater,
            'trough_repair': r.troughRepair,
            'trough_additional': r.troughAdditional,
            'water_shortage': r.waterShortage,
            'drought_measures': r.droughtMeasures,
            'immediate_fodder_needed_mt': r.immediateFodderNeededMt,
            'remarks': r.remarks,
            'status': r.status.label,
          }),
        )
        .timeout(const Duration(seconds: 12));
    return res.statusCode == 200 || res.statusCode == 201;
  }

  static Future<List<Map<String, dynamic>>> pullReports({
    required String baseUrl,
    required String token,
    String? period,
  }) async {
    final q = period != null ? '?period=${Uri.encodeComponent(period)}' : '';
    final res = await http.get(
      Uri.parse('${_base(baseUrl)}/api/reports$q'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 12));
    if (res.statusCode != 200) {
      throw StateError('Unable to fetch cloud reports (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return ((data['reports'] as List?) ?? const []).cast<Map<String, dynamic>>();
  }
}
