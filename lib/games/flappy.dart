import 'dart:math';

import 'package:flutter/material.dart';

import 'common.dart';
import 'games_tab.dart';

class _Pipe {
  double x;
  final double gapY;
  bool passed = false;
  _Pipe(this.x, this.gapY);
}

class FlappyGame extends StatefulWidget {
  const FlappyGame({super.key});

  @override
  State<FlappyGame> createState() => _FlappyGameState();
}

class _FlappyGameState extends State<FlappyGame> with SingleTickerProviderStateMixin {
  late final _ticker = createTicker(_onTick);
  final _rng = Random();
  static const _pipeW = 70.0, _gap = 190.0, _ground = 50.0, _r = 18.0;
  double _w = 0, _h = 0, _y = 0, _v = 0;
  List<_Pipe> _pipes = [];
  int _score = 0, _best = 0;
  bool _playing = false, _dead = false;

  @override
  void initState() {
    super.initState();
    GameScores.best('flappy').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  void _tap() {
    if (_dead) return;
    if (!_playing) {
      _playing = true;
      _y = _h / 2;
      _v = 0;
      _pipes = [];
      _score = 0;
      _ticker.start();
    }
    _v = -7.6;
  }

  void _onTick(Duration _) {
    if (_w == 0) return;
    setState(() {
      _v += 0.45;
      _y += _v;
      final speed = 3.0 + min(_score, 20) * 0.08;
      for (final p in _pipes) {
        p.x -= speed;
      }
      _pipes.removeWhere((p) => p.x < -_pipeW);
      if (_pipes.isEmpty || _pipes.last.x < _w - 240) {
        final lo = 90 + _gap / 2, hi = _h - _ground - 40 - _gap / 2;
        _pipes.add(_Pipe(_w, lo + _rng.nextDouble() * max(1.0, hi - lo)));
      }
      final bx = _w * 0.28;
      for (final p in _pipes) {
        if (!p.passed && p.x + _pipeW < bx) {
          p.passed = true;
          _score++;
        }
        if (bx + _r > p.x && bx - _r < p.x + _pipeW && (_y - _r < p.gapY - _gap / 2 || _y + _r > p.gapY + _gap / 2)) {
          _dead = true;
        }
      }
      if (_y - _r < 0 || _y + _r > _h - _ground) _dead = true;
    });
    if (_dead) _end();
  }

  Future<void> _end() async {
    _ticker.stop();
    final rec = await GameScores.submit('flappy', _score);
    if (rec) _best = _score;
    if (!mounted) return;
    await gameOver(context, '🐤', '$_score पाइप पार किए!${rec ? '\nनया रिकॉर्ड! 🎉' : ''}', onAgain: () {
      setState(() {
        _dead = false;
        _playing = false;
        _pipes = [];
        _y = _h / 2;
      });
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('उड़ती चिड़िया 🐤', style: TextStyle(fontWeight: FontWeight.w900))),
      body: LayoutBuilder(builder: (c, box) {
        _w = box.maxWidth;
        _h = box.maxHeight;
        if (!_playing) _y = _h / 2;
        final bx = _w * 0.28;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _tap(),
          child: Stack(children: [
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF81D4FA), Color(0xFFE1F5FE)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            const Positioned(top: 40, left: 30, child: Text('☁️', style: TextStyle(fontSize: 54))),
            const Positioned(top: 120, right: 40, child: Text('☁️', style: TextStyle(fontSize: 40))),
            const Positioned(top: 20, right: 16, child: Text('☀️', style: TextStyle(fontSize: 46))),
            for (final p in _pipes) ...[
              Positioned(left: p.x, top: 0, width: _pipeW, height: max(0.0, p.gapY - _gap / 2), child: const _PipeBox(top: true)),
              Positioned(
                left: p.x,
                top: p.gapY + _gap / 2,
                width: _pipeW,
                height: max(0.0, _h - _ground - p.gapY - _gap / 2),
                child: const _PipeBox(top: false),
              ),
            ],
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: _ground,
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF8D6E63),
                  border: Border(top: BorderSide(color: Color(0xFF66BB6A), width: 12)),
                ),
              ),
            ),
            Positioned(
              left: bx - 24,
              top: _y - 24,
              child: Transform.rotate(
                angle: (_v * 0.06).clamp(-0.5, 1.0),
                child: Transform.flip(flipX: true, child: const Text('🐤', style: TextStyle(fontSize: 42))),
              ),
            ),
            Positioned(
              top: 16,
              left: 0,
              right: 0,
              child: Center(
                child: Text('$_score',
                    style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900, color: Colors.white, shadows: [
                      Shadow(color: Colors.black45, blurRadius: 6, offset: Offset(2, 3)),
                    ])),
              ),
            ),
            if (!_playing)
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 160),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(22)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('👆 स्क्रीन दबाओ', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                    const Text('चिड़िया को पाइपों के बीच से उड़ाओ', style: TextStyle(fontSize: 16)),
                    if (_best > 0) Text('🏅 सबसे अच्छा: $_best', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ]),
        );
      }),
    );
  }
}

class _PipeBox extends StatelessWidget {
  final bool top;
  const _PipeBox({required this.top});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF43A047), Color(0xFF81C784), Color(0xFF2E7D32)]),
        border: Border.all(color: const Color(0xFF1B5E20), width: 3),
        borderRadius: BorderRadius.vertical(
          top: top ? Radius.zero : const Radius.circular(10),
          bottom: top ? const Radius.circular(10) : Radius.zero,
        ),
      ),
    );
  }
}
