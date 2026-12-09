import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// GitHub (docs/ फ़ोल्डर) से कंटेंट लाता है और फ़ोन में सेव (cache) करता है।
/// index.json का "version" बढ़ाने पर ऐप बदला हुआ कंटेंट दोबारा डाउनलोड करता है,
/// बाकी समय फ़ोन में सेव कंटेंट से तुरंत (ऑफ़लाइन भी) खुलता है।
class ContentService {
  ContentService._();
  static final ContentService instance = ContentService._();

  SharedPreferences? _prefs;
  Map<String, dynamic>? index;
  Map<String, dynamic> config = {};
  Map<String, dynamic>? update;

  String get _ver => (index?['version'] ?? 0).toString();
  int get _minute => DateTime.now().millisecondsSinceEpoch ~/ 60000;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    index ??= _cached('index.json');
    if (config.isEmpty) config = _cached('config.json') ?? {};
    try {
      final results = await Future.wait([
        _network('index.json', 't=$_minute'),
        _network('config.json', 't=$_minute'),
        _network('update.json', 't=$_minute'),
      ]).timeout(const Duration(seconds: 6));
      if (results[0] != null) index = results[0];
      if (results[1] != null) config = results[1]!;
      update = results[2];
    } catch (_) {
      // इंटरनेट नहीं है → फ़ोन में सेव कंटेंट से चलेगा
    }
  }

  Future<Map<String, dynamic>?> refreshUpdateInfo() async {
    final u = await _network('update.json', 't=$_minute');
    if (u != null) update = u;
    return update;
  }

  /// किसी भी कंटेंट फ़ाइल को लोड करें (जैसे classes/nursery/hindi.json)
  Future<Map<String, dynamic>?> load(String path) async {
    final cached = _cached(path);
    final upToDate = _prefs?.getString('v_$path') == _ver;
    if (cached != null && upToDate) return cached;
    final net = await _network(path, 'v=$_ver');
    return net ?? cached;
  }

  Future<Map<String, dynamic>?> _network(String path, String query) async {
    for (final base in AppConfig.contentBases) {
      try {
        final uri = Uri.parse('$base$path?$query');
        final res = await http.get(uri).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final body = utf8.decode(res.bodyBytes);
          final data = jsonDecode(body);
          if (data is Map<String, dynamic>) {
            await _prefs?.setString('c_$path', body);
            await _prefs?.setString('v_$path', _ver);
            return data;
          }
        }
      } catch (_) {
        // अगला सर्वर आज़माएँ
      }
    }
    return null;
  }

  /// हमेशा ताज़ा (जैसे ऑनलाइन गेम लिस्ट), नेट न हो तो पुरानी सेव कॉपी
  Future<Map<String, dynamic>?> loadFresh(String path) async {
    final net = await _network(path, 't=${DateTime.now().millisecondsSinceEpoch ~/ 600000}');
    return net ?? _cached(path);
  }

  Map<String, dynamic>? _cached(String path) {
    final str = _prefs?.getString('c_$path');
    if (str == null) return null;
    try {
      final d = jsonDecode(str);
      return d is Map<String, dynamic> ? d : null;
    } catch (_) {
      return null;
    }
  }

  // ---------- बच्चे की प्रगति (सितारे) ----------
  int stars(String key) => _prefs?.getInt('star_$key') ?? 0;

  Future<void> setStars(String key, int value) async {
    if (value > stars(key)) await _prefs?.setInt('star_$key', value);
  }

  int get totalStars {
    final p = _prefs;
    if (p == null) return 0;
    int total = 0;
    for (final k in p.getKeys()) {
      if (k.startsWith('star_')) total += p.getInt(k) ?? 0;
    }
    return total;
  }

  int get lessonsDone {
    final p = _prefs;
    if (p == null) return 0;
    return p.getKeys().where((k) => k.startsWith('star_')).length;
  }

  String get childName => _prefs?.getString('child_name') ?? '';

  Future<void> setChildName(String name) async {
    await _prefs?.setString('child_name', name.trim());
  }
}
