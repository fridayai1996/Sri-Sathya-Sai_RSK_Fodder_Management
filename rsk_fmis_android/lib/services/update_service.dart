import 'dart:convert';
import 'package:http/http.dart' as http;

class AppUpdateInfo {
  final String version;
  final int buildNumber;
  final String downloadUrl;
  final String releaseNotes;
  final bool forceUpdate;
  final String source; // 'server' or 'github'

  const AppUpdateInfo({
    required this.version,
    required this.buildNumber,
    required this.downloadUrl,
    required this.releaseNotes,
    this.forceUpdate = false,
    required this.source,
  });
}

class UpdateService {
  static const defaultServerUrl =
      'https://sss-rsk-fmis.sss-collector-peshi.workers.dev';
  static const githubLatestUrl =
      'https://api.github.com/repos/fridayai1996/Sri-Sathya-Sai_RSK_Fodder_Management/releases/latest';

  /// Compares semantic versions like "1.2.0" vs "1.1.0-pilot".
  /// Returns true if [remote] is strictly newer than [current].
  static bool isNewer(String current, String remote) {
    List<int> parse(String v) {
      final clean = v.trim().replaceFirst(RegExp(r'^[vV]'), '').split('-').first;
      final parts = clean.split('.');
      return List<int>.generate(
        3,
        (i) => i < parts.length ? (int.tryParse(parts[i]) ?? 0) : 0,
      );
    }

    final a = parse(current);
    final b = parse(remote);
    for (var i = 0; i < 3; i++) {
      if (b[i] > a[i]) return true;
      if (b[i] < a[i]) return false;
    }
    return false;
  }

  /// Checks `<serverUrl>/api/version` first (managed centrally in Cloudflare D1),
  /// then falls back to GitHub Releases if the server check fails.
  static Future<AppUpdateInfo?> checkForUpdate({
    required String currentVersion,
    String serverUrl = defaultServerUrl,
  }) async {
    final base = serverUrl.trim().isEmpty ? defaultServerUrl : serverUrl.trim();
    final serverInfo = await _tryServer(base);
    if (serverInfo != null &&
        serverInfo.downloadUrl.startsWith('https://') &&
        isNewer(currentVersion, serverInfo.version)) {
      return serverInfo;
    }

    final ghInfo = await _tryGitHub();
    if (ghInfo != null &&
        ghInfo.downloadUrl.startsWith('https://') &&
        isNewer(currentVersion, ghInfo.version)) {
      return ghInfo;
    }
    return null;
  }

  static Future<AppUpdateInfo?> _tryServer(String baseUrl) async {
    try {
      final clean = baseUrl.endsWith('/')
          ? baseUrl.substring(0, baseUrl.length - 1)
          : baseUrl;
      final res = await http
          .get(Uri.parse('$clean/api/version'))
          .timeout(const Duration(seconds: 7));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return AppUpdateInfo(
        version: (data['version'] ?? '').toString(),
        buildNumber: (data['build_number'] as num?)?.toInt() ?? 0,
        downloadUrl: (data['download_url'] ?? '').toString(),
        releaseNotes: (data['release_notes'] ?? '').toString(),
        forceUpdate: data['force_update'] == true,
        source: 'server',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<AppUpdateInfo?> _tryGitHub() async {
    try {
      final res = await http.get(
        Uri.parse(githubLatestUrl),
        headers: const {'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final tag = (data['tag_name'] ?? '').toString();
      final assets = (data['assets'] as List?) ?? const [];
      String dlUrl = (data['html_url'] ?? '').toString();
      for (final a in assets) {
        final name = ((a as Map)['name'] ?? '').toString().toLowerCase();
        if (name.endsWith('.apk')) {
          dlUrl = (a['browser_download_url'] ?? dlUrl).toString();
          break;
        }
      }
      return AppUpdateInfo(
        version: tag.replaceFirst(RegExp(r'^[vV]'), '').split('-').first,
        buildNumber: 0,
        downloadUrl: dlUrl,
        releaseNotes: (data['body'] ?? '').toString(),
        source: 'github',
      );
    } catch (_) {
      return null;
    }
  }
}
