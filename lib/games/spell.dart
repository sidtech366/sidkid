import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/speaker.dart';
import 'common.dart';
import 'games_tab.dart';

class SpellGame extends StatefulWidget {
  const SpellGame({super.key});

  @override
  State<SpellGame> createState() => _SpellGameState();
}

class _SpellGameState extends State<SpellGame> {
  static const _words = [
    ('CAT', '🐱'), ('DOG', '🐶'), ('SUN', '☀️'), ('BUS', '🚌'), ('PEN', '🖊️'), ('CUP', '☕'), ('HAT', '🎩'), ('EGG', '🥚'),
    ('BAT', '🦇'), ('COW', '🐄'), ('PIG', '🐷'), ('KEY', '🔑'), ('FISH', '🐟'), ('BALL', '⚽'), ('CAKE', '🎂'), ('TREE', '🌳'),
    ('STAR', '⭐'), ('MOON', '🌙'), ('FROG', '🐸'), ('DUCK', '🦆'), ('BOOK', '📘'), ('BIRD', '🐦'), ('SHIP', '🚢'), ('KITE', '🪁'),
    ('APPLE', '🍎'), ('HOUSE', '🏠'), ('TIGER', '🐯'), ('TRAIN', '🚆'), ('HORSE', '🐴'), ('MANGO', '🥭'), ('CLOCK', '⏰'), ('ROBOT', '🤖'),
  ];
  final _rng = Random();
  late List<(String, String)> _queue;
  int _round = 0, _score = 0, _wrong = -1;
  String _word = '', _emoji = '', _typed = '';
  List<String> _tiles = [];
  List<bool> _used = [];

  @override
  void initState() {
    super.initState();
    _queue = List.of(_words)..shuffle(_rng);
    _next();
  }

  void _next() {
    final (w, e) = _queue[_round % _queue.length];
    _word = w;
    _emoji = e;
    _typed = '';
    const abc = 'ABCDEFGHIJKLMNOPRSTUVWY';
    _tiles = [...w.split(''), abc[_rng.nextInt(abc.length)], abc[_rng.nextInt(abc.length)]]..shuffle(_rng);
    _used = List.filled(_tiles.length, false);
    _wrong = -1;
    setState(() {});
    Future.delayed(const Duration(milliseconds: 300), () => Speaker.instance.say(w.toLowerCase(), lang: 'en-IN'));
  }

  void _tap(int i) {
    if (_used[i] || _typed.length >= _word.length) return;
    if (_tiles[i] == _word[_typed.length]) {
      HapticFeedback.selectionClick();
      setState(() {
        _used[i] = true;
        _typed += _tiles[i];
        _wrong = -1;
      });
      if (_typed == _word) {
        _score++;
        Speaker.instance.say('${_word.toLowerCase()}. Very good!', lang: 'en-IN');
        Future.delayed(const Duration(milliseconds: 1400), () {
          if (!mounted) return;
          _round++;
          if (_round >= 10) {
            gameOver(context, '🔤', 'शाबाश! 10 शब्द बना लिए!', onAgain: () {
              _round = 0;
              _score = 0;
              _queue.shuffle(_rng);
              _next();
            });
          } else {
            _next();
          }
        });
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _wrong = i);
      Speaker.instance.say('Try again', lang: 'en-IN');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('शब्द बनाओ 🔤  ${_round + 1}/10', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          GestureDetector(
            onTap: () => Speaker.instance.say(_word.toLowerCase(), lang: 'en-IN'),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(30)),
              child: Column(children: [
                Text(_emoji, style: const TextStyle(fontSize: 110)),
                const Text('🔊 सुनने के लिए दबाओ', style: TextStyle(color: Colors.black54)),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            for (var i = 0; i < _word.length; i++)
              Container(
                width: 50,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i < _typed.length ? Colors.green.shade400 : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green, width: 3),
                ),
                child: Text(i < _typed.length ? _typed[i] : '',
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
          ]),
          const SizedBox(height: 28),
          Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
            for (var i = 0; i < _tiles.length; i++)
              AnimatedOpacity(
                opacity: _used[i] ? 0.15 : 1,
                duration: const Duration(milliseconds: 200),
                child: GestureDetector(
                  onTap: () => _tap(i),
                  child: Container(
                    width: 62,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _wrong == i ? Colors.red : Colors.deepOrange,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 3))],
                    ),
                    child: Text(_tiles[i], style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 20),
          ScorePill('✅ $_score', color: Colors.green),
        ]),
      ),
    );
  }
}
