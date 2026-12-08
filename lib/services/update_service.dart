import 'dart:io';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../utils.dart';
import 'content_service.dart';

/// अपडेट सिस्टम: docs/update.json में latest_version_code बढ़ाते ही
/// सभी यूज़र्स को ऐप खोलने पर "नया अपडेट आया है" पॉपअप दिखेगा।
/// "अभी अपडेट करें" दबाने पर नया APK डाउनलोड होगा।
class UpdateService {
  static bool _shownThisSession = false;

  /// फ़ोन के प्रोसेसर के हिसाब से सही (छोटा) APK
  static String _apkUrlForDevice(Map<String, dynamic> u) {
    final v = Platform.version;
    if (v.contains('android_arm64')) return s(u['apk_url']);
    if (v.contains('android_arm') && s(u['apk_url_armv7']).isNotEmpty) return s(u['apk_url_armv7']);
    if (v.contains('android_x64') && s(u['apk_url_x86_64']).isNotEmpty) return s(u['apk_url_x86_64']);
    return s(u['apk_url']);
  }

  static Future<void> check(BuildContext context, {bool manual = false}) async {
    if (!manual && _shownThisSession) return;
    final cs = ContentService.instance;
    final u = manual ? await cs.refreshUpdateInfo() : cs.update;
    final info = await PackageInfo.fromPlatform();
    // split-per-abi में Android versionCode = ABI×1000 + code होता है, इसलिए %1000
    final current = (int.tryParse(info.buildNumber) ?? 0) % 1000;
    final latest = u == null ? 0 : toInt(u['latest_version_code']);

    if (!context.mounted) return;
    if (u == null || latest <= current) {
      if (manual) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ आप नए वर्ज़न (${info.version}) पर हैं')),
        );
      }
      return;
    }

    _shownThisSession = true;
    final force = u['force_update'] == true;
    final url = _apkUrlForDevice(u);
    final notes = strings(u['changelog']);

    await showDialog<void>(
      context: context,
      barrierDismissible: !force,
      builder: (ctx) => PopScope(
        canPop: !force,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Column(
            children: [
              const Text('🚀', style: TextStyle(fontSize: 48)),
              Text(
                'नया अपडेट आया है!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              Text(
                'वर्ज़न ${s(u['latest_version_name'])}',
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
            ],
          ),
          content: Text(
            notes.isEmpty
                ? 'नए पाठ, नए खेल और कई सुधार जोड़े गए हैं।'
                : notes.map((e) => '• $e').join('\n'),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            if (!force)
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('बाद में'),
              ),
            FilledButton.icon(
              onPressed: () async {
                if (url.isEmpty) return;
                await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.system_update_rounded),
              label: const Text('अभी अपडेट करें'),
            ),
          ],
        ),
      ),
    );
  }
}
