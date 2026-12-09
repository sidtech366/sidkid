import 'dart:math';

import 'package:flutter/material.dart';

import 'common.dart';
import 'games_tab.dart';

class Game2048 extends StatefulWidget {
  const Game2048({super.key});

  @override
  State<Game2048> createState() => _Game2048State();
}

class _Game2048State extends State<Game2048> {
  final _rng = Random();
  List<List<int>> _g = [];
  int _score = 0, _best = 0;
  bool _won = false;

  static const _colors = {
    0: Color(0xFFEDE7F6),
    2: Color(0xFFFFF9C4),
    4: Color(0xFFFFECB3),
    8: Color(0xFFFFB74D),
    16: Color(0xFFFF8A65),
    32: Color(0xFFF06292),
    64: Color(0xFFE53935),
    128: Color(0xFFBA68C8),
    256: Color(0xFF7E57C2),
    512: Color(0xFF42A5F5),
    1024: Color(0xFF26A69A),
    2048: Color(0xFF43A047),
  };

  @override
  void initState() {
    super.initState();
    _reset();
    GameScores.best('2048').then((b) {
      if (mounted) setState(() => _best = b);
    });
  }

  void _reset() {
    _g = List.generate(4, (_) => List.filled(4, 0));
    _score = 0;
    _won = false;
    _add();
    _add();
  }

  void _add() {
    final e = [
      for (var r = 0; r < 4; r++)
        for (var c = 0; c < 4; c++)
          if (_g[r][c] == 0) (r, c),
    ];
    if (e.isEmpty) return;
    final (r, c) = e[_rng.nextInt(e.length)];
    _g[r][c] = _rng.nextDouble() < 0.9 ? 2 : 4;
  }

  List<int> _slide(List<int> line) {
    final v = line.where((x) => x != 0).toList();
    final out = <int>[];
    var i = 0;
    while (i < v.length) {
      if (i + 1 < v.length && v[i] == v[i + 1]) {
        out.add(v[i] * 2);
        _score += v[i] * 2;
        i += 2;
      } else {
        out.add(v[i]);
        i++;
      }
    }
    while (out.length < 4) {
      out.add(0);
    }
    return out;
  }

  bool _canMove() {
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 4; c++) {
        if (_g[r][c] == 0) return true;
        if (c < 3 && _g[r][c] == _g[r][c + 1]) return true;
        if (r < 3 && _g[r][c] == _g[r + 1][c]) return true;
      }
    }
    return false;
  }

  void _move(int dx, int dy) {
    var changed = false;
    for (var k = 0; k < 4; k++) {
      final cells = dx != 0
          ? [for (var j = 0; j < 4; j++) (k, dx < 0 ? j : 3 - j)]
          : [for (var j = 0; j < 4; j++) (dy < 0 ? j : 3 - j, k)];
      final line = [for (final (r, c) in cells) _g[r][c]];
      final res = _slide(line);
      for (var j = 0; j < 4; j++) {
        final (r, c) = cells[j];
        if (_g[r][c] != res[j]) changed = true;
        _g[r][c] = res[j];
      }
    }
    if (!changed) return;
    _add();
    setState(() {});
    if (!_won && _g.any((row) => row.contains(2048))) {
      _won = true;
      _finish('🏆', 'कमाल! 2048 बन गया!');
    } else if (!_canMove()) {
      _finish('🧩', 'चालें खत्म!');
    }
  }

  Future<void> _finish(String emoji, String msg) async {
    final rec = await GameScores.submit('2048', _score);
    if (rec) _best = _score;
    if (!mounted) return;
    await gameOver(context, emoji, '$msg\nस्कोर: $_score${rec ? '\nनया रिकॉर्ड! 🎉' : ''}', onAgain: () => setState(_reset));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('2048 🔢', style: TextStyle(fontWeight: FontWeight.w900))),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            ScorePill('स्कोर $_score', color: Colors.deepPurple),
            ScorePill('🏅 $_best', color: Colors.orange),
            IconButton.filledTonal(onPressed: () => setState(_reset), icon: const Icon(Icons.refresh_rounded)),
          ]),
        ),
        const Text('स्वाइप करके एक जैसे नंबर मिलाओ', style: TextStyle(fontSize: 16, color: Colors.black54)),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: AspectRatio(
                aspectRatio: 1,
                child: SwipeDetector(
                  onSwipe: _move,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: const Color(0xFFB39DDB), borderRadius: BorderRadius.circular(20)),
                    child: LayoutBuilder(builder: (c, box) {
                      final cell = box.maxWidth / 4;
                      return Stack(children: [
                        for (var r = 0; r < 4; r++)
                          for (var col = 0; col < 4; col++)
                            Positioned(
                              left: col * cell,
                              top: r * cell,
                              width: cell,
                              height: cell,
                              child: Padding(
                                padding: const EdgeInsets.all(5),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  decoration: BoxDecoration(
                                    color: _colors[_g[r][col]] ?? Colors.black87,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: _g[r][col] == 0
                                      ? null
                                      : FittedBox(
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: Text('${_g[r][col]}',
                                                style: TextStyle(
                                                  fontSize: 34,
                                                  fontWeight: FontWeight.w900,
                                                  color: _g[r][col] <= 4 ? Colors.brown : Colors.white,
                                                )),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                      ]);
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 12), child: ArrowPad(onMove: _move, color: Colors.deepPurple)),
      ]),
    );
  }
}
