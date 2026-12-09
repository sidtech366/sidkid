import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/speaker.dart';
import 'common.dart';
import 'games_tab.dart';

class SimonGame extends StatefulWidget {
  const SimonGame({super.key});

  @override
  State<SimonGame> createState() => _SimonGameState();
}

class _SimonGameState extends State<SimonGame> {
  static const _cols = [Color(0xFFE53935), Color(0xFF43A047), Color(0xFF1E88E5), Color(0xFFFDD835)];
  static const _emo = ['🍎', '🐸', '🐳', '🌟'];
  final _rng = Random();
  final _seq = <int>[];
  int _idx = 0, _lit = -1, _best = 0;
  bool _showing = false, _started = false;

  @override
  void initState() {
    super.initState();
    GameScores.best('simon').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  void _start() {
    _seq.clear();
    setState(() => _started = true);
    _round();
  }

  Future<void> _round() async {
    _seq.add(_rng.nextInt(4));
    _idx = 0;
    setState(() => _showing = true);
    await Future.delayed(const Duration(milliseconds: 700));
    final on = max(250, 550 - _seq.length * 20);
    for (final s in _seq) {
      if (!mounted) return;
      setState(() => _lit = s);
      HapticFeedback.selectionClick();
      await Future.delayed(Duration(milliseconds: on));
      if (!mounted) return;
      setState(() => _lit = -1);
      await Future.delayed(const Duration(milliseconds: 200));
    }
    if (mounted) setState(() => _showing = false);
  }

  Future<void> _tap(int i) async {
    if (_showing || !_started) return;
    setState(() => _lit = i);
    Future.delayed(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _lit = -1);
    });
    if (_seq[_idx] != i) {
      _started = false;
      final level = _seq.length - 1;
      final rec = await GameScores.submit('simon', level);
      if (rec) _best = level;
      if (!mounted) return;
      await gameOver(context, '🧠', 'तुमने $level लेवल पार किए!${rec ? '\nनया रिकॉर्ड! 🎉' : ''}', onAgain: _start);
      return;
    }
    _idx++;
    if (_idx == _seq.length) {
      if (_seq.length % 5 == 0) Speaker.instance.say('वाह! बहुत बढ़िया याददाश्त');
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _round();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF263238),
      appBar: AppBar(title: const Text('रंग याद रखो 🌈', style: TextStyle(fontWeight: FontWeight.w900))),
      body: !_started
          ? Container(
              color: const Color(0xFFFFF8E1),
              child: StartPanel(
                emoji: '🌈',
                title: 'रंग याद रखो',
                help: 'जिस क्रम में रंग चमकें, उसी क्रम में दबाओ।\nहर बार एक रंग बढ़ेगा!',
                best: _best,
                onStart: _start,
              ),
            )
          : Column(children: [
              const SizedBox(height: 16),
              Text(_showing ? '👀 ध्यान से देखो...' : '👆 अब तुम्हारी बारी',
                  style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.w800)),
              Text('लेवल ${_seq.length}', style: const TextStyle(fontSize: 18, color: Colors.white70)),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GridView.count(
                      padding: const EdgeInsets.all(20),
                      crossAxisCount: 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 0; i < 4; i++)
                          GestureDetector(
                            onTapDown: (_) => _tap(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 120),
                              decoration: BoxDecoration(
                                color: _lit == i ? Color.lerp(_cols[i], Colors.white, 0.55) : _cols[i].withValues(alpha: 0.75),
                                borderRadius: BorderRadius.circular(32),
                                boxShadow: _lit == i ? [BoxShadow(color: _cols[i], blurRadius: 30, spreadRadius: 4)] : null,
                              ),
                              alignment: Alignment.center,
                              child: AnimatedScale(
                                scale: _lit == i ? 1.3 : 1,
                                duration: const Duration(milliseconds: 120),
                                child: Text(_emo[i], style: const TextStyle(fontSize: 56)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
    );
  }
}
