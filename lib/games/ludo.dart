import 'dart:math';

import 'package:flutter/material.dart';

import '../services/speaker.dart';
import 'games_tab.dart';

// 15×15 बोर्ड. रंग: 0 लाल (ऊपर-बाएँ), 1 हरा (ऊपर-दाएँ), 2 पीला (नीचे-दाएँ), 3 नीला (नीचे-बाएँ)
typedef _P = (int, int); // (row, col)

final List<_P> _track = () {
  final t = <_P>[];
  for (var c = 0; c <= 5; c++) {
    t.add((6, c));
  }
  for (var r = 5; r >= 0; r--) {
    t.add((r, 6));
  }
  t.add((0, 7));
  for (var r = 0; r <= 5; r++) {
    t.add((r, 8));
  }
  for (var c = 9; c <= 14; c++) {
    t.add((6, c));
  }
  t.add((7, 14));
  for (var c = 14; c >= 9; c--) {
    t.add((8, c));
  }
  for (var r = 9; r <= 14; r++) {
    t.add((r, 8));
  }
  t.add((14, 7));
  for (var r = 14; r >= 9; r--) {
    t.add((r, 6));
  }
  for (var c = 5; c >= 0; c--) {
    t.add((8, c));
  }
  t.add((7, 0));
  return t; // 52 खाने
}();

const _start = [1, 14, 27, 40];
const _safe = {1, 9, 14, 22, 27, 35, 40, 48};
const _home = <List<_P>>[
  [(7, 1), (7, 2), (7, 3), (7, 4), (7, 5)],
  [(1, 7), (2, 7), (3, 7), (4, 7), (5, 7)],
  [(7, 13), (7, 12), (7, 11), (7, 10), (7, 9)],
  [(13, 7), (12, 7), (11, 7), (10, 7), (9, 7)],
];
const _yard = <List<_P>>[
  [(1, 1), (1, 4), (4, 1), (4, 4)],
  [(1, 10), (1, 13), (4, 10), (4, 13)],
  [(10, 10), (10, 13), (13, 10), (13, 13)],
  [(10, 1), (10, 4), (13, 1), (13, 4)],
];
const _colors = [Color(0xFFE53935), Color(0xFF43A047), Color(0xFFFDD835), Color(0xFF1E88E5)];
const _names = ['लाल', 'हरा', 'पीला', 'नीला'];

/// pos: -1 घर (yard), 0..50 रास्ता, 51..55 होम कॉलम, 56 पहुँच गया
_P _cellOf(int color, int token, int pos) {
  if (pos < 0) return _yard[color][token];
  if (pos <= 50) return _track[(_start[color] + pos) % 52];
  if (pos <= 55) return _home[color][pos - 51];
  return (7, 7);
}

class LudoGame extends StatefulWidget {
  const LudoGame({super.key});

  @override
  State<LudoGame> createState() => _LudoGameState();
}

class _LudoGameState extends State<LudoGame> {
  final _rng = Random();
  List<int> _active = []; // खेल रहे रंग
  Set<int> _bots = {};
  late List<List<int>> _pos;
  int _ti = 0; // _active में किसकी बारी
  int _dice = 0;
  bool _rolled = false, _busy = false;
  String _msg = '';

  int get _turn => _active[_ti];

  void _setup(List<int> colors, Set<int> bots) {
    setState(() {
      _active = colors;
      _bots = bots;
      _pos = List.generate(4, (_) => List.filled(4, -1));
      _ti = 0;
      _dice = 0;
      _rolled = false;
      _busy = false;
      _msg = '${_names[_turn]} की बारी — पासा फेंको';
    });
    _maybeBot();
  }

  List<int> _movable(int c, int d) => [
        for (var t = 0; t < 4; t++)
          if ((_pos[c][t] < 0 && d == 6) || (_pos[c][t] >= 0 && _pos[c][t] + d <= 56)) t,
      ];

  Future<void> _roll() async {
    if (_busy || _rolled) return;
    _busy = true;
    for (var k = 0; k < 8; k++) {
      await Future.delayed(const Duration(milliseconds: 55));
      if (!mounted) return;
      setState(() => _dice = _rng.nextInt(6) + 1);
    }
    _busy = false;
    final m = _movable(_turn, _dice);
    if (m.isEmpty) {
      setState(() => _msg = '${_names[_turn]}: कोई चाल नहीं');
      await Future.delayed(const Duration(milliseconds: 700));
      _next(false);
      return;
    }
    setState(() {
      _rolled = true;
      _msg = '${_names[_turn]}: कौन सी गोटी चलानी है? दबाओ';
    });
    if (_bots.contains(_turn)) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) _move(_botPick(m));
    } else if (m.length == 1 || m.every((t) => _pos[_turn][t] == _pos[_turn][m.first])) {
      await Future.delayed(const Duration(milliseconds: 250));
      if (mounted) _move(m.first);
    }
  }

  int? _captureAt(int c, int newPos) {
    if (newPos < 0 || newPos > 50) return null;
    final abs = (_start[c] + newPos) % 52;
    if (_safe.contains(abs)) return null;
    for (final o in _active) {
      if (o == c) continue;
      for (var t = 0; t < 4; t++) {
        final p = _pos[o][t];
        if (p >= 0 && p <= 50 && (_start[o] + p) % 52 == abs) return o * 4 + t;
      }
    }
    return null;
  }

  int _botPick(List<int> m) {
    final c = _turn;
    int np(int t) => _pos[c][t] < 0 ? 0 : _pos[c][t] + _dice;
    for (final t in m) {
      if (_captureAt(c, np(t)) != null) return t;
    }
    for (final t in m) {
      if (_pos[c][t] < 0) return t;
    }
    for (final t in m) {
      if (np(t) == 56) return t;
    }
    m.sort((a, b) => _pos[c][b].compareTo(_pos[c][a]));
    return m.first;
  }

  Future<void> _move(int t) async {
    final c = _turn;
    if (!_rolled || _busy || !_movable(c, _dice).contains(t)) return;
    _busy = true;
    _rolled = false;
    var extra = _dice == 6;
    if (_pos[c][t] < 0) {
      setState(() => _pos[c][t] = 0);
    } else {
      final to = _pos[c][t] + _dice;
      while (_pos[c][t] < to) {
        await Future.delayed(const Duration(milliseconds: 120));
        if (!mounted) return;
        setState(() => _pos[c][t]++);
      }
    }
    final cap = _captureAt(c, _pos[c][t]);
    if (cap != null) {
      setState(() => _pos[cap ~/ 4][cap % 4] = -1);
      Speaker.instance.say('कट गई!');
      extra = true;
    }
    if (_pos[c][t] == 56) {
      Speaker.instance.say('गोटी घर पहुँच गई!');
      extra = true;
      if (_pos[c].every((p) => p == 56)) {
        _busy = false;
        final msg = _bots.contains(c) ? 'कंप्यूटर (${_names[c]}) जीत गया!' : '${_names[c]} जीत गया! 🎉';
        await gameOver(context, '🏆', msg, onAgain: () => _setup(_active, _bots));
        return;
      }
    }
    _busy = false;
    _next(extra);
  }

  void _next(bool extra) {
    if (!mounted) return;
    setState(() {
      if (!extra) _ti = (_ti + 1) % _active.length;
      _rolled = false;
      _msg = '${_names[_turn]} की बारी${extra ? ' (फिर से!)' : ''}';
    });
    _maybeBot();
  }

  void _maybeBot() {
    if (_active.isNotEmpty && _bots.contains(_turn)) {
      Future.delayed(const Duration(milliseconds: 650), () {
        if (mounted) _roll();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('लूडो 🎲', style: TextStyle(fontWeight: FontWeight.w900))),
      body: _active.isEmpty ? _chooser() : _game(),
    );
  }

  Widget _chooser() {
    Widget btn(String t, List<int> c, Set<int> b) => Padding(
          padding: const EdgeInsets.all(6),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(270, 54)),
            onPressed: () => _setup(c, b),
            child: Text(t, style: const TextStyle(fontSize: 18)),
          ),
        );
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('🎲', style: TextStyle(fontSize: 80)),
        btn('मैं vs कंप्यूटर', [0, 2], {2}),
        btn('मैं vs 3 कंप्यूटर', [0, 1, 2, 3], {1, 2, 3}),
        btn('2 दोस्त', [0, 2], <int>{}),
        btn('3 दोस्त', [0, 1, 2], <int>{}),
        btn('4 दोस्त', [0, 1, 2, 3], <int>{}),
      ]),
    );
  }

  Widget _game() {
    return LayoutBuilder(builder: (ctx, box) {
      final size = min(box.maxWidth - 12, box.maxHeight - 170);
      final cell = size / 15;
      final movable = _rolled && !_bots.contains(_turn) ? _movable(_turn, _dice).toSet() : <int>{};
      // एक ही खाने पर कई गोटियाँ → थोड़ा खिसकाओ
      final count = <_P, int>{};
      final tokens = <Widget>[];
      for (final c in _active) {
        for (var t = 0; t < 4; t++) {
          final p = _pos[c][t];
          final cellP = _cellOf(c, t, p);
          final k = count[cellP] ?? 0;
          count[cellP] = k + 1;
          final off = k == 0 ? Offset.zero : Offset((k % 2) * 0.3 - 0.15, (k ~/ 2) * 0.3 - 0.15) * cell;
          final canMove = c == _turn && movable.contains(t);
          tokens.add(AnimatedPositioned(
            key: ValueKey('t$c$t'),
            duration: const Duration(milliseconds: 110),
            left: cellP.$2 * cell + cell * 0.1 + off.dx,
            top: cellP.$1 * cell + cell * 0.1 + off.dy,
            child: GestureDetector(
              onTap: canMove ? () => _move(t) : null,
              child: Container(
                width: cell * 0.8,
                height: cell * 0.8,
                decoration: BoxDecoration(
                  color: _colors[c],
                  shape: BoxShape.circle,
                  border: Border.all(color: canMove ? Colors.black : Colors.white, width: canMove ? 3 : 2),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 3, offset: Offset(1, 2))],
                ),
              ),
            ),
          ));
        }
      }
      return Column(children: [
        const SizedBox(height: 6),
        Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(children: [
              CustomPaint(size: Size(size, size), painter: _LudoPainter()),
              ...tokens,
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(_msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const Spacer(),
        GestureDetector(
          onTap: (_bots.contains(_turn) || _rolled) ? null : _roll,
          child: Container(
            width: 86,
            height: 86,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: _colors[_turn],
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
            ),
            alignment: Alignment.center,
            child: Text(_dice == 0 ? '🎲' : ['⚀', '⚁', '⚂', '⚃', '⚄', '⚅'][_dice - 1],
                style: const TextStyle(fontSize: 62, height: 1, color: Colors.white)),
          ),
        ),
      ]);
    });
  }
}

class _LudoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    Rect r(int row, int col, [int h = 1, int w = 1]) => Rect.fromLTWH(col * cell, row * cell, w * cell, h * cell);
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    // चार घर
    final yards = [(0, 0), (0, 9), (9, 9), (9, 0)];
    for (var c = 0; c < 4; c++) {
      final (yr, yc) = yards[c];
      canvas.drawRect(r(yr, yc, 6, 6), Paint()..color = _colors[c]);
      canvas.drawRRect(RRect.fromRectAndRadius(r(yr + 1, yc + 1, 4, 4).deflate(cell * 0.1), Radius.circular(cell * 0.5)),
          Paint()..color = Colors.white);
      for (final (sr, sc) in _yard[c]) {
        canvas.drawCircle(r(sr, sc).center, cell * 0.42, Paint()..color = _colors[c].withValues(alpha: 0.35));
      }
    }
    // रास्ता
    final line = Paint()
      ..color = Colors.black26
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 52; i++) {
      final (tr, tc) = _track[i];
      final cr = r(tr, tc);
      final si = _start.indexOf(i);
      if (si >= 0) canvas.drawRect(cr, Paint()..color = _colors[si]);
      canvas.drawRect(cr, line);
      if (_safe.contains(i) && si < 0) {
        final tp = TextPainter(text: TextSpan(text: '⭐', style: TextStyle(fontSize: cell * 0.6)), textDirection: TextDirection.ltr)
          ..layout();
        tp.paint(canvas, cr.center - Offset(tp.width / 2, tp.height / 2));
      }
    }
    for (var c = 0; c < 4; c++) {
      for (final (hr, hc) in _home[c]) {
        canvas.drawRect(r(hr, hc), Paint()..color = _colors[c]);
        canvas.drawRect(r(hr, hc), line);
      }
    }
    // बीच का घर (चार त्रिकोण)
    final ctr = r(7, 7).center;
    final corners = [r(6, 6).topLeft, r(6, 8).topRight, r(8, 8).bottomRight, r(8, 6).bottomLeft];
    // लाल बाएँ, हरा ऊपर, पीला दाएँ, नीला नीचे
    final tri = [
      [corners[3], corners[0]],
      [corners[0], corners[1]],
      [corners[1], corners[2]],
      [corners[2], corners[3]],
    ];
    for (var c = 0; c < 4; c++) {
      final p = Path()
        ..moveTo(tri[c][0].dx, tri[c][0].dy)
        ..lineTo(tri[c][1].dx, tri[c][1].dy)
        ..lineTo(ctr.dx, ctr.dy)
        ..close();
      canvas.drawPath(p, Paint()..color = _colors[c]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
