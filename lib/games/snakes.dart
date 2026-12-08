import 'dart:math';

import 'package:flutter/material.dart';

import '../services/speaker.dart';
import 'games_tab.dart';

const _snakes = {16: 6, 47: 26, 49: 11, 56: 53, 62: 19, 64: 60, 87: 24, 93: 73, 95: 75, 98: 78};
const _ladders = {1: 38, 4: 14, 9: 31, 21: 42, 28: 84, 36: 44, 51: 67, 71: 91, 80: 100};

/// खाना (1-100) → बोर्ड पर (row, col), नीचे-बाएँ से 1, साँप जैसी ज़िग-ज़ैग
Offset _cellCenter(int n, double cell) {
  final i = n - 1;
  final rowFromBottom = i ~/ 10;
  var col = i % 10;
  if (rowFromBottom.isOdd) col = 9 - col;
  final row = 9 - rowFromBottom;
  return Offset((col + 0.5) * cell, (row + 0.5) * cell);
}

class SnakesGame extends StatefulWidget {
  const SnakesGame({super.key});

  @override
  State<SnakesGame> createState() => _SnakesGameState();
}

class _SnakesGameState extends State<SnakesGame> {
  final _rng = Random();
  int _players = 0; // 0 = अभी चुना नहीं
  bool _vsComputer = true;
  List<int> _pos = [];
  int _turn = 0, _dice = 1;
  bool _rolling = false;
  String _msg = '';
  static const _tokens = ['🔴', '🔵', '🟢', '🟡'];
  static const _names = ['लाल', 'नीला', 'हरा', 'पीला'];

  void _setup(int n, bool vsComputer) {
    setState(() {
      _players = n;
      _vsComputer = vsComputer;
      _pos = List.filled(n, 0);
      _turn = 0;
      _msg = '${_names[0]} की बारी — पासा दबाओ';
    });
  }

  bool get _isComputerTurn => _vsComputer && _turn == 1;

  Future<void> _roll() async {
    if (_rolling) return;
    _rolling = true;
    for (var k = 0; k < 8; k++) {
      await Future.delayed(const Duration(milliseconds: 60));
      if (!mounted) return;
      setState(() => _dice = _rng.nextInt(6) + 1);
    }
    final p = _turn;
    var to = _pos[p] + _dice;
    if (to > 100) {
      setState(() => _msg = '${_names[p]}: ठीक 100 पर पहुँचने के लिए सही अंक चाहिए');
    } else {
      // एक-एक खाना चलो
      while (_pos[p] < to) {
        await Future.delayed(const Duration(milliseconds: 140));
        if (!mounted) return;
        setState(() => _pos[p]++);
      }
      if (_ladders.containsKey(to)) {
        to = _ladders[to]!;
        Speaker.instance.say('वाह! सीढ़ी!');
        _msg = '${_names[p]} 🪜 सीढ़ी चढ़ा → $to';
      } else if (_snakes.containsKey(to)) {
        to = _snakes[to]!;
        Speaker.instance.say('अरे! साँप ने काटा');
        _msg = '${_names[p]} 🐍 साँप → $to';
      } else {
        _msg = '';
      }
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      setState(() => _pos[p] = to);
      if (to == 100) {
        _rolling = false;
        final win = _vsComputer && p == 1 ? 'कंप्यूटर जीत गया! फिर कोशिश करो' : '${_names[p]} जीत गया! 🎉';
        await gameOver(context, '🏆', win, onAgain: () => _setup(_players, _vsComputer));
        return;
      }
    }
    if (_dice != 6) _turn = (_turn + 1) % _players;
    setState(() {
      final extra = _dice == 6 ? ' (6 आया, फिर से!)' : '';
      _msg = '${_msg.isEmpty ? '' : '$_msg\n'}${_names[_turn]} की बारी$extra';
    });
    _rolling = false;
    if (_isComputerTurn) {
      await Future.delayed(const Duration(milliseconds: 700));
      if (mounted) _roll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('साँप-सीढ़ी 🐍🪜', style: TextStyle(fontWeight: FontWeight.w900))),
      body: _players == 0 ? _chooser() : _board(),
    );
  }

  Widget _chooser() {
    Widget btn(String t, int n, bool vc) => Padding(
          padding: const EdgeInsets.all(6),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(260, 54)),
            onPressed: () => _setup(n, vc),
            child: Text(t, style: const TextStyle(fontSize: 18)),
          ),
        );
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('🎲', style: TextStyle(fontSize: 80)),
        btn('कंप्यूटर के साथ (2)', 2, true),
        btn('2 दोस्त', 2, false),
        btn('3 दोस्त', 3, false),
        btn('4 दोस्त', 4, false),
      ]),
    );
  }

  Widget _board() {
    return LayoutBuilder(builder: (c, box) {
      final size = min(box.maxWidth - 16, box.maxHeight - 190);
      final cell = size / 10;
      return Column(children: [
        const SizedBox(height: 8),
        Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Stack(children: [
              CustomPaint(size: Size(size, size), painter: _BoardPainter()),
              for (var p = 0; p < _players; p++)
                if (_pos[p] > 0)
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 180),
                    left: _cellCenter(_pos[p], cell).dx - cell * 0.35 + (p % 2) * cell * 0.2,
                    top: _cellCenter(_pos[p], cell).dy - cell * 0.35 + (p ~/ 2) * cell * 0.2,
                    child: Text(_tokens[p], style: TextStyle(fontSize: cell * 0.5)),
                  ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 12, children: [
          for (var p = 0; p < _players; p++)
            Chip(
              backgroundColor: p == _turn ? Colors.amber.shade200 : null,
              label: Text('${_tokens[p]} ${_vsComputer && p == 1 ? 'कंप्यूटर' : _names[p]}: ${_pos[p]}'),
            ),
        ]),
        Text(_msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const Spacer(),
        GestureDetector(
          onTap: _isComputerTurn ? null : _roll,
          child: Container(
            width: 84,
            height: 84,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 4))],
            ),
            alignment: Alignment.center,
            child: Text(['⚀', '⚁', '⚂', '⚃', '⚄', '⚅'][_dice - 1], style: const TextStyle(fontSize: 64, height: 1)),
          ),
        ),
      ]);
    });
  }
}

class _BoardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 10;
    final colors = [const Color(0xFFFFF59D), const Color(0xFFB3E5FC), const Color(0xFFC8E6C9), const Color(0xFFFFCCBC)];
    for (var n = 1; n <= 100; n++) {
      final c = _cellCenter(n, cell);
      final r = Rect.fromCenter(center: c, width: cell, height: cell);
      canvas.drawRect(r, Paint()..color = colors[(n + (n - 1) ~/ 10) % 4]);
      final tp = TextPainter(
        text: TextSpan(text: '$n', style: TextStyle(fontSize: cell * 0.26, color: Colors.black54, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, r.topLeft + const Offset(2, 1));
    }
    // सीढ़ियाँ
    final lp = Paint()
      ..color = const Color(0xFF8D6E63)
      ..strokeWidth = cell * 0.08
      ..strokeCap = StrokeCap.round;
    _ladders.forEach((a, b) {
      final p1 = _cellCenter(a, cell), p2 = _cellCenter(b, cell);
      final d = p2 - p1;
      final len = d.distance;
      final nrm = Offset(-d.dy / len, d.dx / len) * (cell * 0.18);
      canvas.drawLine(p1 + nrm, p2 + nrm, lp);
      canvas.drawLine(p1 - nrm, p2 - nrm, lp);
      final rungs = (len / (cell * 0.45)).floor();
      for (var k = 1; k < rungs; k++) {
        final m = p1 + d * (k / rungs);
        canvas.drawLine(m + nrm, m - nrm, lp..strokeWidth = cell * 0.05);
      }
      lp.strokeWidth = cell * 0.08;
    });
    // साँप (लहरदार)
    _snakes.forEach((a, b) {
      final head = _cellCenter(a, cell), tail = _cellCenter(b, cell);
      final d = tail - head;
      final len = d.distance;
      final nrm = Offset(-d.dy / len, d.dx / len);
      final path = Path()..moveTo(head.dx, head.dy);
      const segs = 24;
      for (var k = 1; k <= segs; k++) {
        final t = k / segs;
        final w = sin(t * pi * 4) * cell * 0.25 * (1 - t * 0.5);
        final p = head + d * t + nrm * w;
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xCC2E7D32)
            ..style = PaintingStyle.stroke
            ..strokeWidth = cell * 0.18
            ..strokeCap = StrokeCap.round);
      canvas.drawCircle(head, cell * 0.17, Paint()..color = const Color(0xFF1B5E20));
      canvas.drawCircle(head + const Offset(-3, -2), 2, Paint()..color = Colors.white);
      canvas.drawCircle(head + const Offset(3, -2), 2, Paint()..color = Colors.white);
    });
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
