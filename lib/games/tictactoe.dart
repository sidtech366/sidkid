import 'dart:math';

import 'package:flutter/material.dart';

import 'games_tab.dart';

class TicTacToeGame extends StatefulWidget {
  const TicTacToeGame({super.key});

  @override
  State<TicTacToeGame> createState() => _TicTacToeGameState();
}

class _TicTacToeGameState extends State<TicTacToeGame> {
  static const _lines = [
    [0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6],
  ];
  final _rng = Random();
  List<String> _b = List.filled(9, '');
  bool _busy = false;

  String? _winner(List<String> b) {
    for (final l in _lines) {
      if (b[l[0]].isNotEmpty && b[l[0]] == b[l[1]] && b[l[1]] == b[l[2]]) return b[l[0]];
    }
    if (!b.contains('')) return 'draw';
    return null;
  }

  int? _find(String p) {
    for (final l in _lines) {
      final v = l.map((i) => _b[i]).toList();
      if (v.where((x) => x == p).length == 2 && v.contains('')) return l[v.indexOf('')];
    }
    return null;
  }

  void _tap(int i) {
    if (_busy || _b[i].isNotEmpty || _winner(_b) != null) return;
    setState(() => _b[i] = 'X');
    if (_check()) return;
    _busy = true;
    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      final empty = [for (var k = 0; k < 9; k++) if (_b[k].isEmpty) k];
      // थोड़ा आसान कंप्यूटर: कभी-कभी गलती करता है
      int move = _find('O') ?? (_rng.nextDouble() < 0.75 ? _find('X') : null) ??
          (_b[4].isEmpty ? 4 : empty[_rng.nextInt(empty.length)]);
      setState(() => _b[move] = 'O');
      _busy = false;
      _check();
    });
  }

  bool _check() {
    final w = _winner(_b);
    if (w == null) return false;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      gameOver(
        context,
        w == 'X' ? '🏆' : (w == 'O' ? '🤖' : '🤝'),
        w == 'X' ? 'शाबाश! तुम जीत गए!' : (w == 'O' ? 'कंप्यूटर जीता, फिर कोशिश करो!' : 'बराबरी!'),
        onAgain: () => setState(() => _b = List.filled(9, '')),
      );
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('X-O ❌⭕', style: TextStyle(fontWeight: FontWeight.w900))),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('तुम ❌ हो', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          SizedBox(
            width: 320,
            height: 320,
            child: GridView.count(
              crossAxisCount: 3,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: List.generate(9, (i) {
                return GestureDetector(
                  onTap: () => _tap(i),
                  child: Container(
                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(18)),
                    alignment: Alignment.center,
                    child: Text(_b[i] == 'X' ? '❌' : (_b[i] == 'O' ? '⭕' : ''), style: const TextStyle(fontSize: 54)),
                  ),
                );
              }),
            ),
          ),
        ]),
      ),
    );
  }
}
