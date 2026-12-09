import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'games_tab.dart';

class _Drop {
  final double x;
  double y;
  final String emoji;
  final bool bad;
  final double speed;
  _Drop(this.x, this.y, this.emoji, this.bad, this.speed);
}

class CatchFruitGame extends StatefulWidget {
  const CatchFruitGame({super.key});

  @override
  State<CatchFruitGame> createState() => _CatchFruitGameState();
}

class _CatchFruitGameState extends State<CatchFruitGame> with SingleTickerProviderStateMixin {
  late final _ticker = createTicker(_onTick);
  static const _fruits = ['🍎', '🍌', '🍇', '🍓', '🍊', '🍉', '🍒', '🥭', '🍍'];
  final _rng = Random();
  final _drops = <_Drop>[];
  double _w = 0, _h = 0, _bx = 0.5;
  int _score = 0, _lives = 3, _best = 0;
  bool _playing = false;
  String _pop = '';

  @override
  void initState() {
    super.initState();
    GameScores.best('catch').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  void _start() {
    _drops.clear();
    _score = 0;
    _lives = 3;
    _bx = 0.5;
    _playing = true;
    _ticker.start();
    setState(() {});
  }

  void _onTick(Duration _) {
    if (_h == 0) return;
    final level = _score / 10;
    setState(() {
      if (_rng.nextDouble() < 0.025 + level * 0.004) {
        final bad = _rng.nextDouble() < min(0.35, 0.15 + level * 0.03);
        _drops.add(_Drop(0.08 + _rng.nextDouble() * 0.84, -40, bad ? '💣' : _fruits[_rng.nextInt(_fruits.length)], bad,
            2.4 + _rng.nextDouble() * 1.5 + level * 0.35));
      }
      final basketY = _h - 110;
      for (final d in _drops.toList()) {
        d.y += d.speed;
        final caught = d.y > basketY - 30 && d.y < basketY + 30 && (d.x - _bx).abs() * _w < 55;
        if (caught) {
          _drops.remove(d);
          if (d.bad) {
            _lives--;
            _pop = '💥';
            HapticFeedback.heavyImpact();
          } else {
            _score++;
            _pop = '+1';
            HapticFeedback.selectionClick();
          }
        } else if (d.y > _h) {
          _drops.remove(d);
          if (!d.bad) {
            _lives--;
            _pop = '😢';
          }
        }
      }
    });
    if (_lives <= 0) _end();
  }

  Future<void> _end() async {
    _ticker.stop();
    _playing = false;
    final rec = await GameScores.submit('catch', _score);
    if (rec) _best = _score;
    if (!mounted) return;
    await gameOver(context, '🧺', '$_score फल पकड़े!${rec ? '\nनया रिकॉर्ड! 🎉' : ''}', onAgain: _start);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('फल पकड़ो 🧺', style: TextStyle(fontWeight: FontWeight.w900))),
      body: !_playing && _drops.isEmpty && _score == 0
          ? StartPanel(
              emoji: '🧺',
              title: 'फल पकड़ो',
              help: 'टोकरी को उँगली से खिसकाओ और गिरते फल पकड़ो।\nफल गिरा या 💣 पकड़ा तो एक ❤️ जाएगा।',
              best: _best,
              color: Colors.orange,
              onStart: _start,
            )
          : LayoutBuilder(builder: (c, box) {
              _w = box.maxWidth;
              _h = box.maxHeight;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (d) => setState(() => _bx = (_bx + d.delta.dx / _w).clamp(0.05, 0.95)),
                onTapDown: (d) => setState(() => _bx = (d.localPosition.dx / _w).clamp(0.05, 0.95)),
                child: Stack(children: [
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFB3E5FC), Color(0xFFDCEDC8)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  const Positioned(top: 30, left: 10, child: Text('🌳', style: TextStyle(fontSize: 70))),
                  const Positioned(top: 50, right: 10, child: Text('🌳', style: TextStyle(fontSize: 60))),
                  for (final d in _drops)
                    Positioned(left: d.x * _w - 22, top: d.y - 22, child: Text(d.emoji, style: const TextStyle(fontSize: 40))),
                  Positioned(
                    left: _bx * _w - 45,
                    top: _h - 140,
                    child: Column(children: [
                      Text(_pop, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: Colors.deepOrange)),
                      const Text('🧺', style: TextStyle(fontSize: 70)),
                    ]),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      ScorePill('🍎 $_score', color: Colors.orange),
                      Text('❤️' * max(0, _lives), style: const TextStyle(fontSize: 26)),
                    ]),
                  ),
                ]),
              );
            }),
    );
  }
}
