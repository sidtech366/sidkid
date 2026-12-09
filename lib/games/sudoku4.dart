import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/speaker.dart';
import 'games_tab.dart';

class Sudoku4Game extends StatefulWidget {
  const Sudoku4Game({super.key});

  @override
  State<Sudoku4Game> createState() => _Sudoku4GameState();
}

class _Sudoku4GameState extends State<Sudoku4Game> {
  static const _sets = [
    ['🍎', '🍌', '🍇', '🍊'],
    ['🐶', '🐱', '🐰', '🐻'],
    ['1', '2', '3', '4'],
  ];
  final _rng = Random();
  List<List<int>> _sol = [], _cur = [];
  List<List<bool>> _fixed = [];
  int _set = 0, _sel = -1, _bad = -1, _hard = 0;

  @override
  void initState() {
    super.initState();
    _new();
  }

  void _new() {
    var g = [
      [0, 1, 2, 3],
      [2, 3, 0, 1],
      [1, 0, 3, 2],
      [3, 2, 1, 0],
    ];
    final perm = [0, 1, 2, 3]..shuffle(_rng);
    g = [for (final r in g) [for (final v in r) perm[v]]];
    if (_rng.nextBool()) g = [g[1], g[0], g[2], g[3]];
    if (_rng.nextBool()) g = [g[0], g[1], g[3], g[2]];
    if (_rng.nextBool()) g = [g[2], g[3], g[0], g[1]];
    if (_rng.nextBool()) g = [for (final r in g) [r[1], r[0], r[2], r[3]]];
    if (_rng.nextBool()) g = [for (final r in g) [r[0], r[1], r[3], r[2]]];
    if (_rng.nextBool()) g = [for (var c = 0; c < 4; c++) [for (var r = 0; r < 4; r++) g[r][c]]];
    _sol = g;
    final cells = [for (var i = 0; i < 16; i++) i]..shuffle(_rng);
    final hide = cells.take(6 + _hard * 2).toSet();
    _cur = [for (var r = 0; r < 4; r++) [for (var c = 0; c < 4; c++) hide.contains(r * 4 + c) ? -1 : g[r][c]]];
    _fixed = [for (var r = 0; r < 4; r++) [for (var c = 0; c < 4; c++) _cur[r][c] >= 0]];
    _sel = -1;
    _bad = -1;
  }

  void _place(int v) {
    if (_sel < 0) return;
    final r = _sel ~/ 4, c = _sel % 4;
    if (_sol[r][c] == v) {
      HapticFeedback.selectionClick();
      setState(() {
        _cur[r][c] = v;
        _bad = -1;
        _sel = -1;
      });
      if (_cur.every((row) => !row.contains(-1))) {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          gameOver(context, '🧩', 'शाबाश! सुडोकू हल हो गया!', onAgain: () => setState(() {
                _hard = min(2, _hard + 1);
                _new();
              }));
        });
      }
    } else {
      HapticFeedback.heavyImpact();
      setState(() => _bad = _sel);
      Speaker.instance.say('यह यहाँ नहीं आएगा, फिर सोचो');
    }
  }

  @override
  Widget build(BuildContext context) {
    final sym = _sets[_set];
    return Scaffold(
      appBar: AppBar(title: const Text('मिनी सुडोकू 🧩', style: TextStyle(fontWeight: FontWeight.w900))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          const Text('हर लाइन, हर खड़ी लाइन और हर 2×2 डिब्बे में\nचारों चीज़ें एक-एक बार आएँ',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('🍎 फल')),
              ButtonSegment(value: 1, label: Text('🐶 जानवर')),
              ButtonSegment(value: 2, label: Text('1️⃣ अंक')),
            ],
            selected: {_set},
            onSelectionChanged: (s) => setState(() => _set = s.first),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(border: Border.all(color: Colors.indigo, width: 4), borderRadius: BorderRadius.circular(10)),
                child: Column(children: [
                  for (var r = 0; r < 4; r++)
                    Expanded(
                      child: Row(children: [
                        for (var c = 0; c < 4; c++)
                          Expanded(
                            child: GestureDetector(
                              onTap: _fixed[r][c] || _cur[r][c] >= 0 ? null : () => setState(() => _sel = r * 4 + c),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _bad == r * 4 + c
                                      ? Colors.red.shade100
                                      : _sel == r * 4 + c
                                          ? Colors.yellow.shade200
                                          : (_fixed[r][c] ? Colors.indigo.shade50 : Colors.white),
                                  border: Border(
                                    right: BorderSide(color: Colors.indigo, width: c == 1 ? 3 : 0.6),
                                    bottom: BorderSide(color: Colors.indigo, width: r == 1 ? 3 : 0.6),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(_cur[r][c] >= 0 ? sym[_cur[r][c]] : '',
                                    style: TextStyle(
                                      fontSize: 40,
                                      fontWeight: FontWeight.w900,
                                      color: _fixed[r][c] ? Colors.indigo : Colors.green.shade700,
                                    )),
                              ),
                            ),
                          ),
                      ]),
                    ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(_sel < 0 ? 'पहले खाली खाना चुनो' : 'अब सही चीज़ दबाओ', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(spacing: 12, children: [
            for (var v = 0; v < 4; v++)
              SizedBox(
                width: 70,
                height: 70,
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: _sel < 0 ? null : () => _place(v),
                  child: Text(sym[v], style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          OutlinedButton.icon(onPressed: () => setState(_new), icon: const Icon(Icons.refresh), label: const Text('नई पहेली')),
        ]),
      ),
    );
  }
}
