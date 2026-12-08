import 'package:flutter/material.dart';

import 'games_tab.dart';

class MemoryGame extends StatefulWidget {
  const MemoryGame({super.key});

  @override
  State<MemoryGame> createState() => _MemoryGameState();
}

class _MemoryGameState extends State<MemoryGame> {
  static const _pool = ['🐶', '🐱', '🦁', '🐘', '🍎', '🍌', '🚗', '⭐', '🐸', '🦋', '🌻', '🎈'];
  late List<String> _cards;
  late List<bool> _open, _done;
  int? _first;
  bool _lock = false;
  int _moves = 0;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final pick = (List<String>.from(_pool)..shuffle()).take(8).toList();
    _cards = [...pick, ...pick]..shuffle();
    _open = List.filled(16, false);
    _done = List.filled(16, false);
    _first = null;
    _moves = 0;
    _lock = false;
  }

  void _tap(int i) {
    if (_lock || _open[i] || _done[i]) return;
    setState(() => _open[i] = true);
    if (_first == null) {
      _first = i;
      return;
    }
    final f = _first!;
    _first = null;
    _moves++;
    if (_cards[f] == _cards[i]) {
      setState(() {
        _done[f] = true;
        _done[i] = true;
      });
      if (!_done.contains(false)) {
        gameOver(context, '🧠', 'शाबाश! $_moves चालों में सब जोड़ियाँ मिल गईं!', onAgain: () => setState(_reset));
      }
    } else {
      _lock = true;
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() {
          _open[f] = false;
          _open[i] = false;
          _lock = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('मेमोरी मैच 🧠  चालें: $_moves', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: GridView.count(
            padding: const EdgeInsets.all(16),
            crossAxisCount: 4,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            shrinkWrap: true,
            children: List.generate(16, (i) {
              final show = _open[i] || _done[i];
              return GestureDetector(
                onTap: () => _tap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    color: _done[i] ? Colors.green.shade100 : (show ? Colors.white : Colors.purple.shade400),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))],
                  ),
                  alignment: Alignment.center,
                  child: Text(show ? _cards[i] : '❓', style: const TextStyle(fontSize: 36)),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
