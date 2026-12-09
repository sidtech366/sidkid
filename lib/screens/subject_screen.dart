import 'package:flutter/material.dart';

import '../services/content_service.dart';
import '../utils.dart';
import 'lesson_screens.dart';

Future<void> openSubject(BuildContext context, Map<String, dynamic> subject) {
  return Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => SubjectScreen(data: subject)),
  );
}

/// एक कक्षा के सारे विषय
class ClassScreen extends StatelessWidget {
  final Map<String, dynamic> data;
  const ClassScreen({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final subjects = maps(data['subjects']);
    final color = hexColor(data['color']);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${s(data['emoji'])} ${s(data['name'])}',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: subjects.isEmpty
          ? const Center(child: Text('जल्द आ रहा है... 🚧', style: TextStyle(fontSize: 20)))
          : GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.95,
              children: subjects
                  .map(
                    (sub) => ColorCard(
                      color: sub['color'] == null ? color : hexColor(sub['color']),
                      emoji: s(sub['emoji']),
                      title: s(sub['name']),
                      subtitle: s(sub['sub']),
                      onTap: () => openSubject(context, sub),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}

/// एक विषय: अध्याय (chapters) या सीधे पाठ
class SubjectScreen extends StatefulWidget {
  final Map<String, dynamic> data;
  const SubjectScreen({super.key, required this.data});

  @override
  State<SubjectScreen> createState() => _SubjectScreenState();
}

class _SubjectScreenState extends State<SubjectScreen> {
  late Future<Map<String, dynamic>?> _future;

  @override
  void initState() {
    super.initState();
    _future = ContentService.instance.load(s(widget.data['file']));
  }

  int _chapterStars(String prefix, List<Map<String, dynamic>> lessons) {
    int t = 0;
    for (var i = 0; i < lessons.length; i++) {
      t += ContentService.instance.stars(lessonKey(prefix, lessons[i], i));
    }
    return t;
  }

  @override
  Widget build(BuildContext context) {
    final color = hexColor(widget.data['color']);
    final file = s(widget.data['file']);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${s(widget.data['emoji'])} ${s(widget.data['name'])}',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final chapters = maps(snap.data?['chapters']);
          final lessons = maps(snap.data?['lessons']);
          if (chapters.isEmpty && lessons.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('📶', style: TextStyle(fontSize: 56)),
                  const Text('पाठ लोड नहीं हुए। इंटरनेट चेक करें।', style: TextStyle(fontSize: 18)),
                  TextButton(
                    onPressed: () => setState(() {
                      _future = ContentService.instance.load(file);
                    }),
                    child: const Text('फिर से कोशिश करें'),
                  ),
                ],
              ),
            );
          }
          if (chapters.isEmpty) {
            return LessonListView(lessons: lessons, keyPrefix: file, color: color);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: chapters.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final ch = chapters[i];
              final chLessons = maps(ch['lessons']);
              final prefix = '$file#${s(ch['id']).isEmpty ? 'c$i' : s(ch['id'])}';
              final got = _chapterStars(prefix, chLessons);
              final max = chLessons.length * 3;
              return TapScale(
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          title: Text(
                            '${i + 1}. ${s(ch['title'])}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        body: LessonListView(lessons: chLessons, keyPrefix: prefix, color: color),
                      ),
                    ),
                  );
                  if (mounted) setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: LinearGradient(colors: [color, lighten(color, 0.4)]),
                    boxShadow: [
                      BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: Text(s(ch['emoji']).isEmpty ? '${i + 1}' : s(ch['emoji']),
                            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('अध्याय ${i + 1}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                            Text(
                              s(ch['title']),
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: max == 0 ? 0 : got / max,
                                minHeight: 7,
                                color: Colors.white,
                                backgroundColor: Colors.white24,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${chLessons.length} पाठ\n⭐ $got',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

String lessonKey(String prefix, Map<String, dynamic> lesson, int i) =>
    '$prefix#${s(lesson['id']).isEmpty ? i : s(lesson['id'])}';

/// पाठों की सूची (अध्याय के अंदर या सीधे विषय में)
class LessonListView extends StatefulWidget {
  final List<Map<String, dynamic>> lessons;
  final String keyPrefix;
  final Color color;
  const LessonListView({super.key, required this.lessons, required this.keyPrefix, required this.color});

  @override
  State<LessonListView> createState() => _LessonListViewState();
}

class _LessonListViewState extends State<LessonListView> {
  static const _typeLabel = {
    'cards': '👀 देखो और सुनो',
    'quiz': '🎯 खेलो और जीतो',
    'activity': '🤸 करके सीखो',
    'read': '📚 विस्तार से पढ़ो',
  };

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final lessons = widget.lessons;
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: lessons.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final lesson = lessons[i];
        final key = lessonKey(widget.keyPrefix, lesson, i);
        final stars = ContentService.instance.stars(key);
        final type = s(lesson['type']);
        return TapScale(
          onTap: () async {
            await openLesson(context, lesson, key, color);
            if (mounted) setState(() {});
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: lighten(color, 0.5), width: 2),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: lighten(color, 0.75),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(s(lesson['emoji']), style: const TextStyle(fontSize: 34)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s(lesson['title']), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                      Text(_typeLabel[type] ?? '', style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                ),
                Text(
                  '${'⭐' * stars}${'☆' * (stars >= 3 ? 0 : 3 - stars)}',
                  style: const TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
