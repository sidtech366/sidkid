import 'dart:math';

import 'package:flutter/material.dart';

import 'games_tab.dart';

class SlidePuzzleGame extends StatefulWidget {
  const SlidePuzzleGame({super.key});

  @override
  State<SlidePuzzleGame> createState() => _SlidePuzzleGameState();
}

class _SlidePuzzleGameState extends State<SlidePuzzleGame> {
  final _rng = Random();
  List<int> _t = []; // 0 = खाली
  int _moves = 0;

  @override
  void initState() {
    super.initState();
    _shuffle();
  }

  List<int> _neighbors(int e) => [
        if (e % 3 > 0) e - 1,
        if (e % 3 < 2) e + 1,
        if (e > 2) e - 3,
        if (e < 6) e + 3,
      ];

  // हल होने लायक पहेली: हल हुई स्थिति से उल्टी चालें चलाकर
  void _shuffle() {
    _t = [1, 2, 3, 4, 5, 6, 7, 8, 0];
    var e = 8, prev = -1;
    for (var k = 0; k < 80; k++) {
      final n = _neighbors(e).where((x) => x != prev).toList();
      final m = n[_rng.nextInt(n.length)];
      _t[e] = _t[m];
      _t[m] = 0;
      prev = e;
      e = m;
    }
    _moves = 0;
  }

  bool get _solved {
    for (var i = 0; i < 8; i++) {
      if (_t[i] != i + 1) return false;
    }
    return true;
  }

  void _tap(int i) {
    final e = _t.indexOf(0);
    if (!_neighbors(e).contains(i)) return;
    setState(() {
      _t[e] = _t[i];
      _t[i] = 0;
      _moves++;
    });
    if (_solved) {
      gameOver(context, '🧩', 'वाह! $_moves चालों में पज़ल हल!', onAgain: () => setState(_shuffle));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('स्लाइड पज़ल 🧩  चालें: $_moves', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('खाली जगह के पास वाले नंबर दबाओ, 1 से 8 तक सजाओ', textAlign: TextAlign.center, style: TextStyle(fontSize: 17)),
          const SizedBox(height: 16),
          SizedBox(
            width: 320,
            height: 320,
            child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              physics: const NeverScrollableScrollPhysics(),
              children: List.generate(9, (i) {
                final v = _t[i];
                return GestureDetector(
                  onTap: () => _tap(i),
                  child: Container(
                    decoration: BoxDecoration(
                      color: v == 0 ? Colors.transparent : Colors.teal.shade400,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: v == 0
                        ? null
                        : Text('$v', style: const TextStyle(fontSize: 44, color: Colors.white, fontWeight: FontWeight.w900)),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(onPressed: () => setState(_shuffle), icon: const Icon(Icons.shuffle), label: const Text('नई पहेली')),
        ]),
      ),
    );
  }
}
