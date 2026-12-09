import 'dart:math';

import 'package:flutter/material.dart';

import 'games_tab.dart';

class Connect4Game extends StatefulWidget {
  const Connect4Game({super.key});

  @override
  State<Connect4Game> createState() => _Connect4GameState();
}

class _Connect4GameState extends State<Connect4Game> {
  static const _rows = 6, _cols = 7;
  final _rng = Random();
  List<List<int>> _b = [];
  bool _busy = false, _over = false;
  int _lastR = -1, _lastC = -1;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _b = List.generate(_rows, (_) => List.filled(_cols, 0));
    _busy = false;
    _over = false;
    _lastR = -1;
  }

  int _dropRow(List<List<int>> b, int c) {
    for (var r = _rows - 1; r >= 0; r--) {
      if (b[r][c] == 0) return r;
    }
    return -1;
  }

  bool _win(List<List<int>> b, int p) {
    const dirs = [(0, 1), (1, 0), (1, 1), (1, -1)];
    for (var r = 0; r < _rows; r++) {
      for (var c = 0; c < _cols; c++) {
        if (b[r][c] != p) continue;
        for (final (dr, dc) in dirs) {
          var k = 1;
          while (k < 4) {
            final rr = r + dr * k, cc = c + dc * k;
            if (rr < 0 || rr >= _rows || cc < 0 || cc >= _cols || b[rr][cc] != p) break;
            k++;
          }
          if (k == 4) return true;
        }
      }
    }
    return false;
  }

  List<List<int>> _copy(List<List<int>> b) => [for (final r in b) [...r]];

  bool _canWinNext(List<List<int>> b, int p) {
    for (var c = 0; c < _cols; c++) {
      final r = _dropRow(b, c);
      if (r < 0) continue;
      final t = _copy(b);
      t[r][c] = p;
      if (_win(t, p)) return true;
    }
    return false;
  }

  int _aiMove() {
    final valid = [for (var c = 0; c < _cols; c++) if (_dropRow(_b, c) >= 0) c];
    for (final p in [2, 1]) {
      for (final c in valid) {
        final t = _copy(_b);
        t[_dropRow(t, c)][c] = p;
        if (_win(t, p)) return c;
      }
    }
    // ऐसी चाल जिससे खिलाड़ी को अगली बार जीत न मिले
    final safe = valid.where((c) {
      final t = _copy(_b);
      t[_dropRow(t, c)][c] = 2;
      return !_canWinNext(t, 1);
    }).toList();
    final pool = safe.isEmpty ? valid : safe;
    const order = [3, 2, 4, 1, 5, 0, 6];
    if (_rng.nextDouble() < 0.25) return pool[_rng.nextInt(pool.length)];
    for (final c in order) {
      if (pool.contains(c)) return c;
    }
    return pool.first;
  }

  Future<void> _play(int c) async {
    if (_busy || _over) return;
    final r = _dropRow(_b, c);
    if (r < 0) return;
    setState(() {
      _b[r][c] = 1;
      _lastR = r;
      _lastC = c;
    });
    if (_check(1)) return;
    _busy = true;
    await Future.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    final ac = _aiMove();
    final ar = _dropRow(_b, ac);
    setState(() {
      _b[ar][ac] = 2;
      _lastR = ar;
      _lastC = ac;
    });
    _busy = false;
    _check(2);
  }

  bool _check(int p) {
    final full = _b.every((row) => !row.contains(0));
    if (!_win(_b, p) && !full) return false;
    _over = true;
    final msg = _win(_b, p) ? (p == 1 ? 'शाबाश! तुमने 4 मिला दिए!' : 'कंप्यूटर जीता! फिर कोशिश करो') : 'बराबरी!';
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) gameOver(context, p == 1 ? '🏆' : '🤖', msg, onAgain: () => setState(_reset));
    });
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('चार मिलाओ 🔴🟡', style: TextStyle(fontWeight: FontWeight.w900))),
      body: Column(children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text('तुम 🔴 हो। किसी खाने में दबाओ, गोटी नीचे गिरेगी।\nलाइन में 4 मिलाओ (सीधी, खड़ी या तिरछी)',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 16)),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: _cols / _rows,
              child: Container(
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1565C0),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 10, offset: Offset(0, 6))],
                ),
                child: Row(children: [
                  for (var c = 0; c < _cols; c++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _play(c),
                        child: Column(children: [
                          for (var r = 0; r < _rows; r++)
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _b[r][c] == 1
                                        ? const Color(0xFFE53935)
                                        : _b[r][c] == 2
                                            ? const Color(0xFFFDD835)
                                            : Colors.white,
                                    border: (r == _lastR && c == _lastC) ? Border.all(color: Colors.black54, width: 3) : null,
                                  ),
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: OutlinedButton.icon(onPressed: () => setState(_reset), icon: const Icon(Icons.refresh), label: const Text('नया खेल')),
        ),
      ]),
    );
  }
}
