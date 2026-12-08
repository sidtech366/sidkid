import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'games_tab.dart';

class MathRaceGame extends StatefulWidget {
  const MathRaceGame({super.key});

  @override
  State<MathRaceGame> createState() => _MathRaceGameState();
}

class _MathRaceGameState extends State<MathRaceGame> {
  final _rng = Random();
  Timer? _timer;
  int _left = 60, _score = 0, _level = 0; // 0 = आसान, 1 = मध्यम, 2 = कठिन
  bool _started = false;
  String _q = '';
  int _ans = 0;
  List<int> _opts = [];
  Color? _flash;

  void _start(int level) {
    _level = level;
    _score = 0;
    _left = 60;
    _started = true;
    _next();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        gameOver(context, '🏁', 'समय खत्म! तुम्हारे $_score सही जवाब!', onAgain: () => setState(() => _started = false));
      }
    });
  }

  void _next() {
    final m = [10, 20, 50][_level];
    final op = _level == 0 ? _rng.nextInt(2) : _rng.nextInt(_level == 1 ? 3 : 4);
    int a = _rng.nextInt(m) + 1, b = _rng.nextInt(m) + 1;
    switch (op) {
      case 0:
        _q = '$a + $b';
        _ans = a + b;
      case 1:
        if (b > a) {
          final t = a;
          a = b;
          b = t;
        }
        _q = '$a − $b';
        _ans = a - b;
      case 2:
        a = _rng.nextInt(10) + 1;
        b = _rng.nextInt(10) + 1;
        _q = '$a × $b';
        _ans = a * b;
      default:
        b = _rng.nextInt(9) + 2;
        _ans = _rng.nextInt(10) + 1;
        _q = '${_ans * b} ÷ $b';
    }
    final s = <int>{_ans};
    while (s.length < 4) {
      final v = _ans + _rng.nextInt(11) - 5;
      if (v >= 0) s.add(v);
    }
    _opts = s.toList()..shuffle();
  }

  void _pick(int v) {
    if (_left <= 0) return;
    setState(() {
      if (v == _ans) {
        _score++;
        _flash = Colors.green.shade100;
      } else {
        _flash = Colors.red.shade100;
      }
      _next();
    });
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('गणित रेस ➕', style: TextStyle(fontWeight: FontWeight.w900))),
      backgroundColor: _flash,
      body: Center(
        child: !_started
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('🏎️', style: TextStyle(fontSize: 80)),
                const Text('60 सेकंड में ज़्यादा से ज़्यादा सवाल हल करो!', textAlign: TextAlign.center, style: TextStyle(fontSize: 20)),
                const SizedBox(height: 20),
                for (final (i, t) in [(0, 'आसान (जोड़-घटाव)'), (1, 'मध्यम (+ − ×)'), (2, 'कठिन (+ − × ÷)')])
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(260, 54)),
                      onPressed: () => setState(() => _start(i)),
                      child: Text(t, style: const TextStyle(fontSize: 18)),
                    ),
                  ),
              ])
            : Column(mainAxisSize: MainAxisSize.min, children: [
                Text('⏱️ $_left    ✅ $_score', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 30),
                Text('$_q = ?', style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w900)),
                const SizedBox(height: 30),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: [
                    for (final o in _opts)
                      SizedBox(
                        width: 140,
                        height: 76,
                        child: FilledButton.tonal(
                          onPressed: () => _pick(o),
                          child: Text('$o', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              ]),
      ),
    );
  }
}
