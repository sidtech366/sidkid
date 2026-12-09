import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'games_tab.dart';

class _Brick {
  final Rect r;
  final Color c;
  _Brick(this.r, this.c);
}

class BricksGame extends StatefulWidget {
  const BricksGame({super.key});

  @override
  State<BricksGame> createState() => _BricksGameState();
}

class _BricksGameState extends State<BricksGame> with SingleTickerProviderStateMixin {
  late final _ticker = createTicker(_onTick);
  static const _rowColors = [Color(0xFFE53935), Color(0xFFFB8C00), Color(0xFFFDD835), Color(0xFF43A047), Color(0xFF1E88E5), Color(0xFF8E24AA)];
  static const _padW = 100.0, _padH = 16.0, _ballR = 9.0;
  double _w = 0, _h = 0, _px = 0;
  Offset _ball = Offset.zero, _v = Offset.zero;
  List<_Brick> _bricks = [];
  int _score = 0, _lives = 3, _level = 1, _best = 0;
  bool _launched = false, _ready = false;

  @override
  void initState() {
    super.initState();
    GameScores.best('bricks').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  double get _padY => _h - 70;

  void _setup() {
    const cols = 7;
    final rows = min(6, 3 + _level);
    final bw = (_w - 20) / cols;
    _bricks = [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++) _Brick(Rect.fromLTWH(10 + c * bw + 3, 70 + r * 28.0, bw - 6, 22), _rowColors[r % _rowColors.length]),
    ];
    _px = _w / 2;
    _resetBall();
    _ready = true;
  }

  void _resetBall() {
    _launched = false;
    _ball = Offset(_px, _padY - _ballR - 2);
    _v = Offset.zero;
  }

  void _launch() {
    if (_launched) return;
    _launched = true;
    final sp = 5.5 + _level * 0.6;
    _v = Offset(sp * 0.6 * (Random().nextBool() ? 1 : -1), -sp);
    if (!_ticker.isActive) _ticker.start();
  }

  void _onTick(Duration _) {
    if (!_launched) return;
    setState(() {
      var b = _ball + _v;
      var v = _v;
      if (b.dx < _ballR || b.dx > _w - _ballR) {
        v = Offset(-v.dx, v.dy);
        b = Offset(b.dx.clamp(_ballR, _w - _ballR), b.dy);
      }
      if (b.dy < _ballR + 50) {
        v = Offset(v.dx, v.dy.abs());
      }
      // पैडल
      if (v.dy > 0 && b.dy + _ballR >= _padY && b.dy + _ballR <= _padY + _padH + 10 && (b.dx - _px).abs() <= _padW / 2 + _ballR) {
        final off = (b.dx - _px) / (_padW / 2);
        final sp = v.distance;
        v = Offset(off * sp * 0.75, -sqrt(max(1, sp * sp - pow(off * sp * 0.75, 2))));
        HapticFeedback.selectionClick();
      }
      // ईंट
      final ballRect = Rect.fromCircle(center: b, radius: _ballR);
      for (final br in _bricks) {
        if (br.r.overlaps(ballRect)) {
          _bricks.remove(br);
          _score++;
          final fromSide = _ball.dx < br.r.left || _ball.dx > br.r.right;
          v = fromSide ? Offset(-v.dx, v.dy) : Offset(v.dx, -v.dy);
          break;
        }
      }
      _ball = b;
      _v = v;
      if (b.dy > _h) {
        _lives--;
        _resetBall();
      }
    });
    if (_lives <= 0) {
      _end();
    } else if (_bricks.isEmpty) {
      _level++;
      _ticker.stop();
      setState(_setup);
    }
  }

  Future<void> _end() async {
    _ticker.stop();
    final rec = await GameScores.submit('bricks', _score);
    if (rec) _best = _score;
    if (!mounted) return;
    await gameOver(context, '🧱', '$_score ईंटें तोड़ीं! लेवल $_level${rec ? '\nनया रिकॉर्ड! 🎉' : ''}', onAgain: () {
      setState(() {
        _score = 0;
        _lives = 3;
        _level = 1;
        _setup();
      });
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _movePad(double x) {
    setState(() {
      _px = x.clamp(_padW / 2, _w - _padW / 2);
      if (!_launched) _ball = Offset(_px, _padY - _ballR - 2);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A237E),
      appBar: AppBar(title: const Text('ईंट तोड़ो 🧱', style: TextStyle(fontWeight: FontWeight.w900))),
      body: LayoutBuilder(builder: (c, box) {
        if (_w != box.maxWidth || _h != box.maxHeight || !_ready) {
          _w = box.maxWidth;
          _h = box.maxHeight;
          _setup();
        }
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => _movePad(d.localPosition.dx),
          onTapUp: (d) => setState(_launch),
          child: Stack(children: [
            Positioned.fill(child: CustomPaint(painter: _BricksPainter(_bricks, _ball, _px, _padY, _ballR, _padW, _padH))),
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                ScorePill('🧱 $_score', color: Colors.deepOrange),
                ScorePill('लेवल $_level', color: Colors.teal),
                Text('❤️' * max(0, _lives), style: const TextStyle(fontSize: 22)),
              ]),
            ),
            if (!_launched)
              Positioned(
                left: 0,
                right: 0,
                top: _h * 0.55,
                child: Column(children: [
                  const Text('👆 गेंद छोड़ने के लिए दबाओ\nपैडल को उँगली से खिसकाओ',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                  if (_best > 0) Text('🏅 सबसे अच्छा: $_best', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                ]),
              ),
          ]),
        );
      }),
    );
  }
}

class _BricksPainter extends CustomPainter {
  final List<_Brick> bricks;
  final Offset ball;
  final double px, py, r, pw, ph;
  _BricksPainter(this.bricks, this.ball, this.px, this.py, this.r, this.pw, this.ph);

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bricks) {
      canvas.drawRRect(RRect.fromRectAndRadius(b.r, const Radius.circular(6)), Paint()..color = b.c);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(b.r.left + 3, b.r.top + 3, b.r.width - 6, 5), const Radius.circular(3)),
        Paint()..color = Colors.white30,
      );
    }
    final pad = RRect.fromRectAndRadius(Rect.fromLTWH(px - pw / 2, py, pw, ph), const Radius.circular(10));
    canvas.drawRRect(pad, Paint()..shader = const LinearGradient(colors: [Color(0xFF80DEEA), Color(0xFF00ACC1)]).createShader(pad.outerRect));
    canvas.drawCircle(ball, r + 4, Paint()..color = Colors.white24);
    canvas.drawCircle(ball, r, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
