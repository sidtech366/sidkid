import 'dart:math';

import 'package:flutter/material.dart';

import '../services/speaker.dart';
import 'common.dart';
import 'games_tab.dart';

class CountGame extends StatefulWidget {
  const CountGame({super.key});

  @override
  State<CountGame> createState() => _CountGameState();
}

class _CountGameState extends State<CountGame> {
  static const _things = [
    ('🍎', 'सेब'), ('🐟', 'मछलियाँ'), ('⭐', 'तारे'), ('🎈', 'गुब्बारे'), ('🐥', 'चूज़े'),
    ('🚗', 'गाड़ियाँ'), ('🌸', 'फूल'), ('🦋', 'तितलियाँ'), ('🍌', 'केले'), ('⚽', 'गेंदें'),
  ];
  static const _hiNum = ['', 'एक', 'दो', 'तीन', 'चार', 'पाँच', 'छह', 'सात', 'आठ', 'नौ', 'दस', 'ग्यारह', 'बारह'];
  final _rng = Random();
  int _round = 0, _score = 0, _n = 1, _picked = -1;
  String _emoji = '', _name = '';
  List<int> _opts = [];

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final (e, name) = _things[_rng.nextInt(_things.length)];
    _emoji = e;
    _name = name;
    _n = 1 + _rng.nextInt(min(10, 4 + _round));
    final s = <int>{_n};
    while (s.length < 4) {
      final v = _n + _rng.nextInt(7) - 3;
      if (v >= 1 && v <= 12) s.add(v);
    }
    _opts = s.toList()..shuffle(_rng);
    _picked = -1;
    setState(() {});
    Speaker.instance.say('गिनो, कितने $_name हैं?');
  }

  void _pick(int v) {
    if (_picked >= 0) return;
    setState(() => _picked = v);
    if (v == _n) {
      _score++;
      Speaker.instance.say('शाबाश! ${_hiNum[_n]} $_name');
    } else {
      Speaker.instance.say('नहीं, ये ${_hiNum[_n]} हैं');
    }
    Future.delayed(const Duration(milliseconds: 1700), () {
      if (!mounted) return;
      _round++;
      if (_round >= 10) {
        gameOver(context, '🔢', '10 में से $_score सही!', onAgain: () {
          _round = 0;
          _score = 0;
          _next();
        });
      } else {
        _next();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('गिनो और बताओ 🔢  ${_round + 1}/10', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text('कितने $_name हैं?', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 220),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.lightBlue.shade50, borderRadius: BorderRadius.circular(26)),
            child: Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < _n; i++) Text(_emoji, style: const TextStyle(fontSize: 52)),
            ]),
          ),
          const SizedBox(height: 22),
          Wrap(spacing: 14, runSpacing: 14, alignment: WrapAlignment.center, children: [
            for (final o in _opts)
              SizedBox(
                width: 120,
                height: 80,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _picked < 0
                        ? Colors.blue
                        : o == _n
                            ? Colors.green
                            : (o == _picked ? Colors.red : Colors.blue.shade200),
                  ),
                  onPressed: () => _pick(o),
                  child: Text('$o', style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w900)),
                ),
              ),
          ]),
          const SizedBox(height: 18),
          ScorePill('✅ $_score', color: Colors.blue),
        ]),
      ),
    );
  }
}
