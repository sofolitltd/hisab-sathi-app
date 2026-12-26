import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:ota_update/ota_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// নতুন ভার্সনের তথ্য (GitHub release থেকে)।
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.apkUrl,
    this.sha256,
  });

  final String version;
  final String notes;
  final String apkUrl;

  /// SHA256SUMS.txt থেকে — নামানো ফাইল ঠিক আছে কি না মেলাতে।
  final String? sha256;
}

/// অ্যাপের ভেতর থেকে আপডেট: GitHub-এর সর্বশেষ release দেখে, নতুন হলে ফোনের
/// আর্কিটেকচারের APK নামিয়ে ইন্সটলার খোলে। অ্যাপ Play Store-এ নেই বলে এভাবে।
abstract final class UpdateService {
  static const _repo = 'sofolitltd/hisab-sathi-app';
  static const _kCheckedAt = 'update_checked_at';
  static const _interval = Duration(hours: 12);

  /// শুধু অ্যান্ড্রয়েড অ্যাপে (ওয়েব সবসময় সর্বশেষ)।
  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<String> currentVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  /// নতুন ভার্সন থাকলে তার তথ্য, নইলে null। [force] না দিলে ১২ ঘণ্টায় একবার
  /// দেখে। ইন্টারনেট না থাকলে [force]-এ ত্রুটি ছোড়ে, নইলে চুপচাপ null।
  static Future<AppUpdate?> check({bool force = false}) async {
    if (!supported) return null;
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getInt(_kCheckedAt) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!force && now - last < _interval.inMilliseconds) return null;
    try {
      final res = await http
          .get(
            Uri.parse('https://api.github.com/repos/$_repo/releases/latest'),
            headers: {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) throw Exception('github ${res.statusCode}');
      await prefs.setInt(_kCheckedAt, now);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final latest = (data['tag_name'] as String).replaceFirst('v', '');
      if (!isNewer(latest, await currentVersion())) return null;

      final assets = {
        for (final a in (data['assets'] as List).cast<Map<String, dynamic>>())
          a['name'] as String: a['browser_download_url'] as String,
      };
      final abi = await OtaUpdate().getAbi();
      final name = assets.containsKey('hisab-sathi-$abi.apk')
          ? 'hisab-sathi-$abi.apk'
          : 'hisab-sathi.apk';
      final url = assets[name];
      if (url == null) return null;
      return AppUpdate(
        version: latest,
        notes: _cleanNotes((data['body'] as String?) ?? ''),
        apkUrl: url,
        sha256: await _checksum(assets['SHA256SUMS.txt'], name),
      );
    } catch (_) {
      if (force) rethrow;
      return null;
    }
  }

  /// "1.10.0" > "1.9.3" — সংখ্যা ধরে তুলনা।
  static bool isNewer(String latest, String current) {
    List<int> parts(String v) =>
        v.split('+').first.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final a = parts(latest), b = parts(current);
    for (var i = 0; i < 3; i++) {
      final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
      if (x != y) return x > y;
    }
    return false;
  }

  /// রিলিজ নোট থেকে ইন্সটলের নির্দেশনা বাদ — অ্যাপ নিজেই ইন্সটল করবে।
  static String _cleanNotes(String body) {
    final i = body.indexOf('**ইন্সটল');
    return (i < 0 ? body : body.substring(0, i)).replaceAll('**', '').trim();
  }

  static Future<String?> _checksum(String? url, String file) async {
    if (url == null) return null;
    try {
      final res = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 15));
      for (final line in const LineSplitter().convert(res.body)) {
        final parts = line.trim().split(RegExp(r'\s+'));
        if (parts.length == 2 && parts[1] == file) return parts[0];
      }
    } catch (_) {}
    return null;
  }

  /// APK নামানো ও ইন্সটলার খোলা — অগ্রগতির ঘটনা আসে।
  static Stream<OtaEvent> install(AppUpdate u) => OtaUpdate().execute(
    u.apkUrl,
    destinationFilename: 'hisab-sathi.apk',
    sha256checksum: u.sha256,
  );
}
