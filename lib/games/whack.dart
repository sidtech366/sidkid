import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'common.dart';
import 'games_tab.dart';

class WhackGame extends StatefulWidget {
  const WhackGame({super.key});

  @override
  State<WhackGame> createState() => _WhackGameState();
}

class _WhackGameState extends State<WhackGame> {
  final _rng = Random();
  Timer? _spawn, _clock;
  int _mole = -1, _hit = -1, _left = 30, _score = 0, _best = 0;
  bool _bomb = false, _running = false;

  @override
  void initState() {
    super.initState();
    GameScores.best('whack').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  void _start() {
    setState(() {
      _running = true;
      _score = 0;
      _left = 30;
      _mole = -1;
    });
    _spawn?.cancel();
    _spawn = Timer.periodic(const Duration(milliseconds: 820), (_) {
      if (!mounted) return;
      setState(() {
        var m = _rng.nextInt(9);
        if (m == _mole) m = (m + 1) % 9;
        _mole = m;
        _bomb = _rng.nextDouble() < 0.18;
        _hit = -1;
      });
    });
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) _end();
    });
  }

  Future<void> _end() async {
    _spawn?.cancel();
    _clock?.cancel();
    setState(() {
      _running = false;
      _mole = -1;
    });
    final rec = await GameScores.submit('whack', _score);
    if (rec) _best = _score;
    if (!mounted) return;
    await gameOver(context, '🐭', '$_score चूहे पकड़े!${rec ? '\nनया रिकॉर्ड! 🎉' : ''}', onAgain: _start);
  }

  void _tap(int i) {
    if (!_running || i != _mole) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (_bomb) {
        _score = max(0, _score - 2);
      } else {
        _score++;
      }
      _hit = i;
      _mole = -1;
    });
  }

  @override
  void dispose() {
    _spawn?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFC5E1A5),
      appBar: AppBar(title: const Text('चूहा पकड़ो 🐭', style: TextStyle(fontWeight: FontWeight.w900))),
      body: !_running
          ? StartPanel(
              emoji: '🐭',
              title: 'चूहा पकड़ो',
              help: 'बिल से निकलते चूहे को जल्दी से दबाओ!\n💣 बम मत दबाना, 2 अंक कटेंगे।',
              best: _best,
              color: Colors.brown,
              onStart: _start,
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  ScorePill('⏱️ $_left', color: Colors.red),
                  ScorePill('🐭 $_score', color: Colors.brown),
                ]),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      mainAxisSpacing: 18,
                      crossAxisSpacing: 18,
                      children: List.generate(9, (i) {
                        final up = i == _mole;
                        return GestureDetector(
                          onTapDown: (_) => _tap(i),
                          child: Stack(alignment: Alignment.bottomCenter, children: [
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF5D4037),
                                  borderRadius: const BorderRadius.all(Radius.elliptical(120, 46)),
                                  border: Border.all(color: const Color(0xFF3E2723), width: 4),
                                ),
                              ),
                            ),
                            AnimatedSlide(
                              offset: up ? const Offset(0, -0.12) : const Offset(0, 0.6),
                              duration: const Duration(milliseconds: 160),
                              child: AnimatedOpacity(
                                opacity: up ? 1 : 0,
                                duration: const Duration(milliseconds: 120),
                                child: Text(_bomb ? '💣' : '🐭', style: const TextStyle(fontSize: 58)),
                              ),
                            ),
                            if (_hit == i) const Positioned(top: 0, child: Text('💥', style: TextStyle(fontSize: 40))),
                          ]),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ]),
    );
  }
}
