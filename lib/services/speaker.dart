import 'package:flutter_tts/flutter_tts.dart';

/// बोलकर पढ़ाने के लिए (फ़ोन की Text-to-Speech, ऑफ़लाइन भी चलती है)
class Speaker {
  Speaker._();
  static final Speaker instance = Speaker._();

  final FlutterTts _tts = FlutterTts();

  Future<void> say(String text, {String lang = 'hi-IN'}) async {
    if (text.trim().isEmpty) return;
    try {
      await _tts.stop();
      await _tts.setLanguage(lang);
      await _tts.setSpeechRate(0.42);
      await _tts.setPitch(1.1);
      await _tts.speak(text);
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
