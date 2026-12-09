import 'dart:async';

import 'package:flutter/material.dart';

import '../services/ads_service.dart';
import '../services/content_service.dart';
import '../services/speaker.dart';
import '../utils.dart';
import 'read_lesson.dart';

Future<void> openLesson(
  BuildContext context,
  Map<String, dynamic> lesson,
  String key,
  Color color,
) {
  final type = s(lesson['type']);
  Widget page;
  if (type == 'quiz') {
    page = QuizLesson(lesson: lesson, lessonKey: key, color: color);
  } else if (type == 'read') {
    page = ReadLesson(lesson: lesson, lessonKey: key, color: color);
  } else if (type == 'activity') {
    page = ActivityLesson(lesson: lesson, lessonKey: key, color: color);
  } else {
    page = CardsLesson(lesson: lesson, lessonKey: key, color: color);
  }
  return Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
}

String _lang(Map<String, dynamic> item, Map<String, dynamic> lesson) {
  final l = s(item['lang']);
  if (l.isNotEmpty) return l;
  final ll = s(lesson['lang']);
  return ll.isEmpty ? 'hi-IN' : ll;
}

/// पाठ पूरा → सितारे, शाबाशी, फिर (कभी-कभी) ऐड
Future<void> finishLesson(BuildContext context, String key, int stars) async {
  await ContentService.instance.setStars(key, stars);
  Speaker.instance.say(stars >= 3 ? 'शाबाश! बहुत बढ़िया!' : 'अच्छा किया! थोड़ा और अभ्यास करो।');
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(stars >= 3 ? '🏆' : '👍', style: const TextStyle(fontSize: 72)),
          Text(
            stars >= 3 ? 'शाबाश!' : 'अच्छा किया!',
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            '${'⭐' * stars}${'☆' * (stars >= 3 ? 0 : 3 - stars)}',
            style: const TextStyle(fontSize: 34),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Text('आगे बढ़ें ➜', style: TextStyle(fontSize: 18)),
          ),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  Navigator.pop(context);
  AdsService.instance.maybeShowInterstitial();
}

// =============== 1) कार्ड / कहानी: देखो और सुनो ===============
class CardsLesson extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final String lessonKey;
  final Color color;
  const CardsLesson({super.key, required this.lesson, required this.lessonKey, required this.color});

  @override
  State<CardsLesson> createState() => _CardsLessonState();
}

class _CardsLessonState extends State<CardsLesson> {
  final PageController _pc = PageController();
  late final List<Map<String, dynamic>> _items = maps(widget.lesson['items']);
  int _i = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_items.isNotEmpty) _speak(_items[0]);
    });
  }

  void _speak(Map<String, dynamic> it) {
    var text = s(it['speak']);
    if (text.isEmpty) text = [s(it['big']), s(it['word']), s(it['text'])].where((e) => e.isNotEmpty).join(', ');
    Speaker.instance.say(text, lang: _lang(it, widget.lesson));
  }

  void _next() {
    if (_i >= _items.length - 1) {
      finishLesson(context, widget.lessonKey, 3);
    } else {
      _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    }
  }

  @override
  void dispose() {
    Speaker.instance.stop();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    return Scaffold(
      appBar: AppBar(title: Text(s(widget.lesson['title']), style: const TextStyle(fontWeight: FontWeight.w900))),
      body: _items.isEmpty
          ? const Center(child: Text('जल्द आ रहा है 🚧'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: (_i + 1) / _items.length,
                      minHeight: 10,
                      color: color,
                      backgroundColor: lighten(color, 0.8),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _pc,
                    itemCount: _items.length,
                    onPageChanged: (i) {
                      setState(() => _i = i);
                      _speak(_items[i]);
                    },
                    itemBuilder: (context, i) => _card(_items[i], color),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _roundBtn(Icons.arrow_back_rounded, Colors.grey, _i == 0
                          ? null
                          : () => _pc.previousPage(
                                duration: const Duration(milliseconds: 350),
                                curve: Curves.easeOut,
                              )),
                      _roundBtn(Icons.volume_up_rounded, Colors.orange, () => _speak(_items[_i]), big: true),
                      _roundBtn(
                        _i == _items.length - 1 ? Icons.check_rounded : Icons.arrow_forward_rounded,
                        Colors.green,
                        _next,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _roundBtn(IconData icon, Color c, VoidCallback? onTap, {bool big = false}) {
    final size = big ? 76.0 : 60.0;
    return Opacity(
      opacity: onTap == null ? 0.35 : 1,
      child: TapScale(
        onTap: onTap ?? () {},
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: c.withValues(alpha: 0.4), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Icon(icon, color: Colors.white, size: big ? 40 : 30),
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> it, Color color) {
    final big = s(it['big']);
    final word = s(it['word']);
    final text = s(it['text']);
    final emoji = s(it['emoji']);
    return GestureDetector(
      onTap: () => _speak(it),
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(36),
          gradient: LinearGradient(
            colors: [color, lighten(color, 0.45)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (emoji.isNotEmpty) Text(emoji, textAlign: TextAlign.center, style: const TextStyle(fontSize: 84)),
                if (big.isNotEmpty)
                  Text(
                    big,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: big.length <= 3 ? 110 : (big.length <= 8 ? 56 : 38),
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1.15,
                    ),
                  ),
                if (word.isNotEmpty)
                  Text(
                    word,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                if (text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, color: Colors.white, height: 1.4),
                    ),
                  ),
                if (it['say_after'] == true)
                  Container(
                    margin: const EdgeInsets.only(top: 18),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                    child: const Text('🎤 अब तुम बोलो!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============== 2) क्विज़: खेलो और जीतो ===============
class QuizLesson extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final String lessonKey;
  final Color color;
  const QuizLesson({super.key, required this.lesson, required this.lessonKey, required this.color});

  @override
  State<QuizLesson> createState() => _QuizLessonState();
}

class _QuizLessonState extends State<QuizLesson> {
  late final List<Map<String, dynamic>> _items = maps(widget.lesson['items']);
  int _q = 0;
  int _score = 0;
  int? _picked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  void _ask() {
    if (_items.isEmpty) return;
    final it = _items[_q];
    final text = s(it['speak']).isEmpty ? s(it['q']) : s(it['speak']);
    Speaker.instance.say(text, lang: _lang(it, widget.lesson));
  }

  Future<void> _pick(int i) async {
    if (_picked != null) return;
    final it = _items[_q];
    final answer = toInt(it['answer']);
    final options = strings(it['options']);
    final ok = i == answer;
    setState(() {
      _picked = i;
      if (ok) _score++;
    });
    if (ok) {
      Speaker.instance.say('शाबाश! सही जवाब!');
    } else {
      final right = answer < options.length ? options[answer] : '';
      Speaker.instance.say('ओह! सही जवाब है $right', lang: _lang(it, widget.lesson));
    }
    await Future<void>.delayed(Duration(milliseconds: ok ? 1300 : 2200));
    if (!mounted) return;
    if (_q >= _items.length - 1) {
      final ratio = _score / _items.length;
      final stars = ratio >= 0.9 ? 3 : (ratio >= 0.6 ? 2 : 1);
      await finishLesson(context, widget.lessonKey, stars);
    } else {
      setState(() {
        _q++;
        _picked = null;
      });
      _ask();
    }
  }

  @override
  void dispose() {
    Speaker.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    if (_items.isEmpty) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('जल्द आ रहा है 🚧')));
    }
    final it = _items[_q];
    final options = strings(it['options']);
    final answer = toInt(it['answer']);
    final emoji = s(it['emoji']);

    return Scaffold(
      appBar: AppBar(
        title: Text(s(widget.lesson['title']), style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('✅ $_score', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'सवाल ${_q + 1} / ${_items.length}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, fontSize: 16),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _ask,
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                gradient: LinearGradient(colors: [color, lighten(color, 0.4)]),
              ),
              child: Column(
                children: [
                  if (emoji.isNotEmpty)
                    Text(emoji, textAlign: TextAlign.center, style: const TextStyle(fontSize: 60)),
                  Text(
                    s(it['q']),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 25,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Icon(Icons.volume_up_rounded, color: Colors.white70),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.7,
            children: List.generate(options.length, (i) {
              Color bg = Colors.white;
              Color fg = Colors.black87;
              if (_picked != null) {
                if (i == answer) {
                  bg = Colors.green;
                  fg = Colors.white;
                } else if (i == _picked) {
                  bg = Colors.redAccent;
                  fg = Colors.white;
                }
              }
              return TapScale(
                onTap: () => _pick(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: lighten(color, 0.4), width: 2),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      options[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: fg),
                    ),
                  ),
                ),
              );
            }),
          ),
          if (_picked != null)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Text(
                _picked == answer ? '🎉 सही जवाब!' : '😮 कोई बात नहीं, अगली बार!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }
}

// =============== 3) एक्टिविटी: करके सीखो (योग, प्रयोग, बोलना) ===============
class ActivityLesson extends StatefulWidget {
  final Map<String, dynamic> lesson;
  final String lessonKey;
  final Color color;
  const ActivityLesson({super.key, required this.lesson, required this.lessonKey, required this.color});

  @override
  State<ActivityLesson> createState() => _ActivityLessonState();
}

class _ActivityLessonState extends State<ActivityLesson> {
  late final List<Map<String, dynamic>> _steps = maps(widget.lesson['steps']);
  int _step = -1; // -1 = परिचय
  Timer? _timer;
  int _left = 0;

  void _go(int i) {
    _timer?.cancel();
    setState(() {
      _step = i;
      _left = 0;
    });
    if (i >= 0 && i < _steps.length) {
      Speaker.instance.say(s(_steps[i]['text']), lang: _lang(_steps[i], widget.lesson));
    }
  }

  void _startTimer(int seconds) {
    _timer?.cancel();
    setState(() => _left = seconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _left--);
      if (_left <= 3 && _left > 0) Speaker.instance.say('$_left');
      if (_left <= 0) {
        t.cancel();
        Speaker.instance.say('बहुत बढ़िया!');
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    Speaker.instance.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color;
    final lesson = widget.lesson;
    Widget body;

    if (_step < 0) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(s(lesson['emoji']), style: const TextStyle(fontSize: 90)),
          Text(
            s(lesson['title']),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          Text(
            s(lesson['intro']),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, height: 1.4),
          ),
          if (s(lesson['note']).isNotEmpty)
            Card(
              margin: const EdgeInsets.only(top: 16),
              color: const Color(0xFFFFF3CD),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('👨‍👩‍👧 ${s(lesson['note'])}', style: const TextStyle(fontSize: 16)),
              ),
            ),
          const SizedBox(height: 26),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.all(18)),
            onPressed: _steps.isEmpty ? null : () => _go(0),
            icon: const Icon(Icons.play_arrow_rounded, size: 30),
            label: const Text('शुरू करें', style: TextStyle(fontSize: 22)),
          ),
        ],
      );
    } else {
      final st = _steps[_step];
      final seconds = toInt(st['seconds']);
      final last = _step == _steps.length - 1;
      body = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('कदम ${_step + 1} / ${_steps.length}', style: const TextStyle(color: Colors.black54, fontSize: 16)),
          const SizedBox(height: 10),
          Text(s(st['emoji']), style: const TextStyle(fontSize: 96)),
          const SizedBox(height: 10),
          Text(
            s(st['text']),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, height: 1.35),
          ),
          const SizedBox(height: 22),
          if (seconds > 0)
            _left > 0
                ? Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 110,
                        height: 110,
                        child: CircularProgressIndicator(
                          value: _left / seconds,
                          strokeWidth: 10,
                          color: color,
                          backgroundColor: lighten(color, 0.8),
                        ),
                      ),
                      Text('$_left', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900)),
                    ],
                  )
                : OutlinedButton.icon(
                    onPressed: () => _startTimer(seconds),
                    icon: const Icon(Icons.timer_rounded),
                    label: Text('$seconds सेकंड का टाइमर', style: const TextStyle(fontSize: 18)),
                  ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.filledTonal(
                iconSize: 30,
                onPressed: () => _go(_step - 1),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              const SizedBox(width: 16),
              IconButton.filledTonal(
                iconSize: 30,
                onPressed: () => Speaker.instance.say(s(st['text']), lang: _lang(st, lesson)),
                icon: const Icon(Icons.volume_up_rounded),
              ),
              const SizedBox(width: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.all(16)),
                onPressed: () {
                  if (last) {
                    _timer?.cancel();
                    finishLesson(context, widget.lessonKey, 3);
                  } else {
                    _go(_step + 1);
                  }
                },
                icon: Icon(last ? Icons.check_rounded : Icons.arrow_forward_rounded),
                label: Text(last ? 'पूरा हुआ' : 'आगे', style: const TextStyle(fontSize: 18)),
              ),
            ],
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(s(lesson['title']), style: const TextStyle(fontWeight: FontWeight.w900))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: body,
        ),
      ),
    );
  }
}
