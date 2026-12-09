import 'dart:math';

import 'package:flutter/material.dart';

import '../services/speaker.dart';
import 'common.dart';
import 'games_tab.dart';

class OddOneGame extends StatefulWidget {
  const OddOneGame({super.key});

  @override
  State<OddOneGame> createState() => _OddOneGameState();
}

class _OddOneGameState extends State<OddOneGame> {
  static const _cats = {
    'फल': ['🍎', '🍌', '🍇', '🍊', '🍓', '🍍', '🥭', '🍉', '🍒', '🍐'],
    'जानवर': ['🐶', '🐱', '🐮', '🐯', '🦁', '🐴', '🐷', '🐰', '🐘', '🐒'],
    'वाहन': ['🚗', '🚌', '🚲', '🚂', '✈️', '🚢', '🛵', '🚜', '🚁', '🚑'],
    'सब्ज़ियाँ': ['🥕', '🥦', '🌽', '🍆', '🥔', '🧅', '🫑', '🥒', '🍅', '🧄'],
    'खेल का सामान': ['⚽', '🏀', '🏏', '🎾', '🏸', '🏓', '🏐', '🥊'],
    'कपड़े': ['👕', '👖', '👗', '🧦', '🧢', '👟', '🧣', '🧤'],
    'पक्षी': ['🐦', '🦆', '🦜', '🦚', '🦉', '🐧', '🦅', '🐓'],
    'पानी के जीव': ['🐟', '🐬', '🐳', '🦈', '🐙', '🦀', '🐢', '🦐'],
  };
  final _rng = Random();
  int _round = 0, _score = 0, _picked = -1;
  List<String> _items = [];
  int _odd = 0;
  String _cat = '';

  @override
  void initState() {
    super.initState();
    _next();
  }

  void _next() {
    final keys = _cats.keys.toList()..shuffle(_rng);
    _cat = keys[0];
    final main = List.of(_cats[keys[0]]!)..shuffle(_rng);
    final other = _cats[keys[1]]!;
    final odd = other[_rng.nextInt(other.length)];
    _items = [...main.take(3), odd]..shuffle(_rng);
    _odd = _items.indexOf(odd);
    _picked = -1;
    setState(() {});
    Speaker.instance.say('इनमें से अलग कौन है?');
  }

  void _pick(int i) {
    if (_picked >= 0) return;
    setState(() => _picked = i);
    if (i == _odd) {
      _score++;
      Speaker.instance.say('शाबाश! बाकी सब $_cat हैं');
    } else {
      Speaker.instance.say('नहीं, बाकी सब $_cat हैं');
    }
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      _round++;
      if (_round >= 10) {
        gameOver(context, '🔍', '10 में से $_score सही!', onAgain: () {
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
      appBar: AppBar(title: Text('अलग कौन? 🔍  ${_round + 1}/10', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('इनमें से कौन अलग है?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const SizedBox(height: 20),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: [
                for (var i = 0; i < 4; i++)
                  GestureDetector(
                    onTap: () => _pick(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      decoration: BoxDecoration(
                        color: _picked < 0
                            ? Colors.white
                            : i == _odd
                                ? Colors.green.shade200
                                : (i == _picked ? Colors.red.shade200 : Colors.white),
                        borderRadius: BorderRadius.circular(26),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
                      ),
                      alignment: Alignment.center,
                      child: Text(_items[i], style: const TextStyle(fontSize: 76)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            if (_picked >= 0) Text('बाकी सब $_cat हैं', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ScorePill('✅ $_score', color: Colors.indigo),
          ]),
        ),
      ),
    );
  }
}
