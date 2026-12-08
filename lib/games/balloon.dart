import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../services/speaker.dart';
import 'games_tab.dart';

class BalloonGame extends StatefulWidget {
  const BalloonGame({super.key});

  @override
  State<BalloonGame> createState() => _BalloonGameState();
}

class _Balloon {
  final String label;
  final Color color;
  final double x;
  double y;
  final double speed;
  bool popped = false;
  _Balloon(this.label, this.color, this.x, this.y, this.speed);
}

class _BalloonGameState extends State<BalloonGame> {
  static const _sets = <String, List<String>>{
    'ABC': ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'K', 'M', 'P', 'S', 'T'],
    'अ आ': ['क', 'ख', 'ग', 'घ', 'च', 'ज', 'त', 'द', 'न', 'प', 'म', 'र', 'स'],
    '123': ['1', '2', '3', '4', '5', '6', '7', '8', '9', '10'],
  };
  static const _colors = [Colors.red, Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.pink, Colors.teal];
  final _rng = Random();
  final _balloons = <_Balloon>[];
  Timer? _tick;
  String? _set;
  String _target = '';
  int _score = 0, _round = 0;

  void _start(String set) {
    _set = set;
    _score = 0;
    _round = 0;
    _newTarget();
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 40), (_) => _step());
  }

  void _newTarget() {
    final list = _sets[_set]!;
    _target = list[_rng.nextInt(list.length)];
    _round++;
    Speaker.instance.say(
      _set == 'ABC' ? 'Pop $_target' : '$_target वाला गुब्बारा फोड़ो',
      lang: _set == 'ABC' ? 'en-IN' : 'hi-IN',
    );
  }

  void _step() {
    if (!mounted) return;
    setState(() {
      for (final b in _balloons) {
        b.y -= b.speed;
      }
      _balloons.removeWhere((b) => b.y < -0.2 || b.popped);
      final hasTarget = _balloons.any((b) => b.label == _target);
      if (_balloons.length < 6 && _rng.nextDouble() < 0.06) {
        final list = _sets[_set]!;
        final label = (!hasTarget && _rng.nextDouble() < 0.5) ? _target : list[_rng.nextInt(list.length)];
        _balloons.add(_Balloon(label, _colors[_rng.nextInt(_colors.length)], 0.05 + _rng.nextDouble() * 0.75, 1.1,
            0.004 + _rng.nextDouble() * 0.004));
      }
    });
  }

  void _pop(_Balloon b) {
    if (b.label == _target) {
      b.popped = true;
      _score++;
      if (_score >= 10) {
        _tick?.cancel();
        gameOver(context, '🎈', 'शाबाश! 10 सही गुब्बारे फोड़े!', onAgain: () => setState(() => _set = null));
        return;
      }
      _newTarget();
    } else {
      Speaker.instance.say(
        _set == 'ABC' ? 'This is ${b.label}' : 'यह ${b.label} है',
        lang: _set == 'ABC' ? 'en-IN' : 'hi-IN',
      );
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_set == null ? 'गुब्बारा फोड़ 🎈' : 'फोड़ो: $_target   ✅ $_score/10',
          style: const TextStyle(fontWeight: FontWeight.w900))),
      body: _set == null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🎈', style: TextStyle(fontSize: 80)),
                const Text('क्या फोड़ना है चुनो', style: TextStyle(fontSize: 22)),
                const SizedBox(height: 16),
                for (final k in _sets.keys)
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(220, 56)),
                      onPressed: () => setState(() => _start(k)),
                      child: Text(k, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
              ]),
            )
          : LayoutBuilder(builder: (c, box) {
              return Stack(children: [
                Positioned.fill(child: Container(color: Colors.lightBlue.shade50)),
                Positioned(
                  top: 8,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: () => Speaker.instance.say(_target, lang: _set == 'ABC' ? 'en-IN' : 'hi-IN'),
                      child: Chip(label: Text('🔊 $_target', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900))),
                    ),
                  ),
                ),
                for (final b in _balloons)
                  Positioned(
                    left: b.x * box.maxWidth,
                    top: b.y * box.maxHeight,
                    child: GestureDetector(
                      onTap: () => _pop(b),
                      child: Container(
                        width: 78,
                        height: 96,
                        decoration: BoxDecoration(
                          color: b.color,
                          borderRadius: const BorderRadius.all(Radius.elliptical(78, 96)),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(2, 4))],
                        ),
                        alignment: Alignment.center,
                        child: Text(b.label,
                            style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ),
              ]);
            }),
    );
  }
}
