import 'package:flutter/material.dart';

import '../services/speaker.dart';
import '../utils.dart';
import 'lesson_screens.dart';

/// बड़े नोट्स: ऊपर से नीचे स्क्रॉल होने वाला पाठ, हर हिस्से के साथ 🔊 बटन
class ReadLesson extends StatelessWidget {
  final Map<String, dynamic> lesson;
  final String lessonKey;
  final Color color;
  const ReadLesson({super.key, required this.lesson, required this.lessonKey, required this.color});

  @override
  Widget build(BuildContext context) {
    final secs = maps(lesson['sections']);
    final lang = s(lesson['lang']).isEmpty ? 'hi-IN' : s(lesson['lang']);
    return PopScope(
      onPopInvokedWithResult: (_, __) => Speaker.instance.stop(),
      child: Scaffold(
        appBar: AppBar(title: Text(s(lesson['title']), style: const TextStyle(fontWeight: FontWeight.w900))),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final sec in secs)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: lighten(color, 0.5), width: 2),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text(s(sec['emoji']), style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s(sec['h']), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: color))),
                    IconButton(
                      icon: const Icon(Icons.volume_up_rounded),
                      onPressed: () => Speaker.instance.say('${s(sec['h'])}. ${strings(sec['p']).join(' ')}', lang: lang),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  for (final line in strings(sec['p']))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('• $line', style: const TextStyle(fontSize: 18, height: 1.4)),
                    ),
                ]),
              ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: color),
              onPressed: () => finishLesson(context, lessonKey, 3),
              child: const Text('पढ़ लिया ✅', style: TextStyle(fontSize: 20)),
            ),
          ],
        ),
      ),
    );
  }
}
