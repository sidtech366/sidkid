import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'common.dart';
import 'games_tab.dart';

class SnakeGame extends StatefulWidget {
  const SnakeGame({super.key});

  @override
  State<SnakeGame> createState() => _SnakeGameState();
}

class _SnakeGameState extends State<SnakeGame> {
  static const _n = 16;
  static const _foods = ['🍎', '🍌', '🍇', '🍓', '🍊', '🍉', '🥕', '🍒'];
  final _rng = Random();
  List<Point<int>> _body = [];
  Point<int> _dir = const Point(1, 0), _next = const Point(1, 0);
  Point<int> _food = const Point(10, 8);
  String _foodEmoji = '🍎';
  Timer? _timer;
  int _score = 0, _best = 0;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    GameScores.best('snake').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  void _start() {
    _body = [const Point(5, 8), const Point(4, 8), const Point(3, 8)];
    _dir = const Point(1, 0);
    _next = _dir;
    _score = 0;
    _placeFood();
    _running = true;
    _schedule();
    setState(() {});
  }

  void _schedule() {
    _timer?.cancel();
    final ms = max(85, 210 - _score * 6);
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) => _tick());
  }

  void _placeFood() {
    Point<int> p;
    do {
      p = Point(_rng.nextInt(_n), _rng.nextInt(_n));
    } while (_body.contains(p));
    _food = p;
    _foodEmoji = _foods[_rng.nextInt(_foods.length)];
  }

  void _tick() {
    if (!mounted || !_running) return;
    _dir = _next;
    final h = _body.first + _dir;
    if (h.x < 0 || h.y < 0 || h.x >= _n || h.y >= _n || _body.sublist(0, _body.length - 1).contains(h)) {
      _end();
      return;
    }
    setState(() {
      _body.insert(0, h);
      if (h == _food) {
        _score++;
        _placeFood();
        if (_score % 3 == 0) _schedule();
      } else {
        _body.removeLast();
      }
    });
  }

  Future<void> _end() async {
    _timer?.cancel();
    setState(() => _running = false);
    final rec = await GameScores.submit('snake', _score);
    if (rec) _best = _score;
    if (!mounted) return;
    await gameOver(context, '🐍', rec ? 'नया रिकॉर्ड! $_score फल खाए 🎉' : 'टक्कर हो गई! $_score फल खाए', onAgain: _start);
  }

  void _turn(int dx, int dy) {
    if (!_running) return;
    if (dx == -_dir.x && dy == -_dir.y) return;
    _next = Point(dx, dy);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('साँप खेल 🐍', style: TextStyle(fontWeight: FontWeight.w900))),
      body: !_running && _body.isEmpty
          ? StartPanel(
              emoji: '🐍',
              title: 'साँप खेल',
              help: 'स्वाइप करो या तीर दबाओ, फल खाओ और लंबे बनो।\nदीवार या खुद से मत टकराना!',
              best: _best,
              color: Colors.green,
              onStart: _start,
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.all(10),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  ScorePill('🍎 $_score', color: Colors.green),
                  ScorePill('🏅 $_best', color: Colors.orange),
                ]),
              ),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: SwipeDetector(
                        onSwipe: _turn,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: CustomPaint(painter: _SnakePainter(_body, _food, _foodEmoji, _n)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: const EdgeInsets.only(bottom: 12, top: 6), child: ArrowPad(onMove: _turn, color: Colors.green)),
            ]),
    );
  }
}

class _SnakePainter extends CustomPainter {
  final List<Point<int>> body;
  final Point<int> food;
  final String foodEmoji;
  final int n;
  _SnakePainter(this.body, this.food, this.foodEmoji, this.n);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / n;
    final a = Paint()..color = const Color(0xFFAED581);
    final b = Paint()..color = const Color(0xFF9CCC65);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        canvas.drawRect(Rect.fromLTWH(x * c, y * c, c, c), (x + y).isEven ? a : b);
      }
    }
    final tp = TextPainter(text: TextSpan(text: foodEmoji, style: TextStyle(fontSize: c * 0.8)), textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, Offset(food.x * c + (c - tp.width) / 2, food.y * c + (c - tp.height) / 2));
    for (var i = body.length - 1; i >= 0; i--) {
      final p = body[i];
      final t = i / max(1, body.length);
      final col = Color.lerp(const Color(0xFF1B5E20), const Color(0xFF66BB6A), t)!;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(p.x * c + 1, p.y * c + 1, c - 2, c - 2), Radius.circular(c * 0.35)),
        Paint()..color = col,
      );
    }
    if (body.isNotEmpty) {
      final h = body.first;
      final ctr = Offset(h.x * c + c / 2, h.y * c + c / 2);
      final w = Paint()..color = Colors.white;
      final k = Paint()..color = Colors.black;
      for (final o in [Offset(-c * 0.18, -c * 0.12), Offset(c * 0.18, -c * 0.12)]) {
        canvas.drawCircle(ctr + o, c * 0.13, w);
        canvas.drawCircle(ctr + o, c * 0.06, k);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
