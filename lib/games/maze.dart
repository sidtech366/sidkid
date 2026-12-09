import 'dart:math';

import 'package:flutter/material.dart';

import '../services/speaker.dart';
import 'common.dart';
import 'games_tab.dart';

// दीवारें bitmask: ऊपर 1, दाएँ 2, नीचे 4, बाएँ 8
class MazeGame extends StatefulWidget {
  const MazeGame({super.key});

  @override
  State<MazeGame> createState() => _MazeGameState();
}

class _MazeGameState extends State<MazeGame> {
  static const _sizes = [5, 7, 9, 11, 13];
  static const _pairs = [('🐭', '🧀'), ('🐰', '🥕'), ('🐶', '🦴'), ('🐝', '🌻'), ('🐵', '🍌')];
  final _rng = Random();
  int _level = 0, _n = 5, _px = 0, _py = 0, _moves = 0;
  List<List<int>> _w = [];

  @override
  void initState() {
    super.initState();
    _build();
  }

  void _build() {
    _n = _sizes[_level];
    _w = List.generate(_n, (_) => List.filled(_n, 15));
    final seen = List.generate(_n, (_) => List.filled(_n, false));
    final stack = <(int, int)>[(0, 0)];
    seen[0][0] = true;
    const dirs = [(0, -1, 1, 4), (1, 0, 2, 8), (0, 1, 4, 1), (-1, 0, 8, 2)];
    while (stack.isNotEmpty) {
      final (x, y) = stack.last;
      final opts = [
        for (final (dx, dy, wall, opp) in dirs)
          if (x + dx >= 0 && x + dx < _n && y + dy >= 0 && y + dy < _n && !seen[y + dy][x + dx]) (dx, dy, wall, opp),
      ];
      if (opts.isEmpty) {
        stack.removeLast();
        continue;
      }
      final (dx, dy, wall, opp) = opts[_rng.nextInt(opts.length)];
      _w[y][x] &= ~wall;
      _w[y + dy][x + dx] &= ~opp;
      seen[y + dy][x + dx] = true;
      stack.add((x + dx, y + dy));
    }
    _px = 0;
    _py = 0;
    _moves = 0;
  }

  void _move(int dx, int dy) {
    final wall = dx == 1 ? 2 : dx == -1 ? 8 : dy == 1 ? 4 : 1;
    if (_w[_py][_px] & wall != 0) return;
    setState(() {
      _px += dx;
      _py += dy;
      _moves++;
    });
    if (_px == _n - 1 && _py == _n - 1) _win();
  }

  Future<void> _win() async {
    Speaker.instance.say('शाबाश! रास्ता मिल गया');
    if (_level == _sizes.length - 1) {
      await gameOver(context, '🏆', 'वाह! सारे ${_sizes.length} लेवल पार!', onAgain: () => setState(() {
            _level = 0;
            _build();
          }));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_pairs[_level].$2, style: const TextStyle(fontSize: 70)),
          Text('लेवल ${_level + 1} पार! 🎉', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
        ]),
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('अगला लेवल ➡️'))],
      ),
    );
    if (!mounted) return;
    setState(() {
      _level++;
      _build();
    });
  }

  @override
  Widget build(BuildContext context) {
    final (hero, goal) = _pairs[_level];
    return Scaffold(
      appBar: AppBar(title: Text('भूल-भुलैया 🌀  लेवल ${_level + 1}', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: Text('$hero को $goal तक पहुँचाओ', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: AspectRatio(
                aspectRatio: 1,
                child: SwipeDetector(
                  onSwipe: _move,
                  child: Container(
                    decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(12)),
                    child: CustomPaint(painter: _MazePainter(_w, _n, _px, _py, hero, goal)),
                  ),
                ),
              ),
            ),
          ),
        ),
        Text('चालें: $_moves', style: const TextStyle(fontSize: 16, color: Colors.black54)),
        Padding(padding: const EdgeInsets.fromLTRB(0, 4, 0, 12), child: ArrowPad(onMove: _move, color: Colors.deepOrange)),
      ]),
    );
  }
}

class _MazePainter extends CustomPainter {
  final List<List<int>> w;
  final int n, px, py;
  final String hero, goal;
  _MazePainter(this.w, this.n, this.px, this.py, this.hero, this.goal);

  void _emoji(Canvas c, String e, double x, double y, double cell) {
    final tp = TextPainter(text: TextSpan(text: e, style: TextStyle(fontSize: cell * 0.72)), textDirection: TextDirection.ltr)..layout();
    tp.paint(c, Offset(x * cell + (cell - tp.width) / 2, y * cell + (cell - tp.height) / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / n;
    final p = Paint()
      ..color = const Color(0xFF6D4C41)
      ..strokeWidth = max(3.0, cell * 0.1)
      ..strokeCap = StrokeCap.round;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final l = x * cell, t = y * cell, r = l + cell, b = t + cell;
        final v = w[y][x];
        if (v & 1 != 0) canvas.drawLine(Offset(l, t), Offset(r, t), p);
        if (v & 2 != 0) canvas.drawLine(Offset(r, t), Offset(r, b), p);
        if (v & 4 != 0) canvas.drawLine(Offset(l, b), Offset(r, b), p);
        if (v & 8 != 0) canvas.drawLine(Offset(l, t), Offset(l, b), p);
      }
    }
    _emoji(canvas, goal, n - 1.0, n - 1.0, cell);
    _emoji(canvas, hero, px.toDouble(), py.toDouble(), cell);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
