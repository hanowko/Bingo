import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';

class AppUpdate {
  static const repository = 'hanowko/Bingo';
  final String version;
  final int build;
  final Uri url;

  const AppUpdate(this.version, this.build, this.url);

  static AppUpdate? parse(Map<String, dynamic> release, int installed) {
    if (release['draft'] != false || release['prerelease'] != false) {
      return null;
    }
    final tag = release['tag_name'];
    if (tag is! String) return null;
    final match = RegExp(r'^v(\d+\.\d+\.\d+)\+([1-9]\d*)$').firstMatch(tag);
    if (match == null) return null;
    final build = int.tryParse(match[2]!);
    if (build == null || build <= installed) return null;
    final assets = release['assets'];
    if (assets is! List) return null;
    for (final item in assets) {
      if (item is! Map ||
          item['state'] != 'uploaded' ||
          item['size'] is! int ||
          item['size'] <= 0) {
        continue;
      }
      final name = item['name'];
      if (name != 'Bingo.apk' && name != 'app-release.apk') continue;
      final url = Uri.tryParse(item['browser_download_url']?.toString() ?? '');
      if (url == null ||
          url.scheme != 'https' ||
          url.host != 'github.com' ||
          url.userInfo.isNotEmpty ||
          url.hasPort ||
          url.hasQuery ||
          url.hasFragment ||
          url.pathSegments.join('/') !=
              '$repository/releases/download/$tag/$name') {
        continue;
      }
      return AppUpdate(match[1]!, build, url);
    }
    return null;
  }

  static Future<AppUpdate?> check() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final package = await PackageInfo.fromPlatform();
    final installed = int.tryParse(package.buildNumber);
    if (installed == null) return null;
    final client = http.Client();
    try {
      final result = await client
          .get(
            Uri.https('api.github.com', '/repos/$repository/releases/latest'),
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Bingo-Android',
            },
          )
          .timeout(const Duration(seconds: 8));
      if (result.statusCode == 404) return null;
      if (result.statusCode != 200) throw const FormatException();
      return parse(
        jsonDecode(utf8.decode(result.bodyBytes)) as Map<String, dynamic>,
        installed,
      );
    } finally {
      client.close();
    }
  }
}
