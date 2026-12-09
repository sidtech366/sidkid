import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// हर खेल का सबसे अच्छा स्कोर फ़ोन में सेव
class GameScores {
  static Future<int> best(String id) async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getInt('best_$id') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// नया रिकॉर्ड बना तो true
  static Future<bool> submit(String id, int score) async {
    try {
      final p = await SharedPreferences.getInstance();
      final b = p.getInt('best_$id') ?? 0;
      if (score > b) {
        await p.setInt('best_$id', score);
        return true;
      }
    } catch (_) {}
    return false;
  }
}

/// स्वाइप पहचानना: (1,0) दाएँ, (-1,0) बाएँ, (0,1) नीचे, (0,-1) ऊपर
class SwipeDetector extends StatefulWidget {
  final Widget child;
  final void Function(int dx, int dy) onSwipe;
  const SwipeDetector({super.key, required this.child, required this.onSwipe});

  @override
  State<SwipeDetector> createState() => _SwipeDetectorState();
}

class _SwipeDetectorState extends State<SwipeDetector> {
  Offset _acc = Offset.zero;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (_) {
        _acc = Offset.zero;
        _done = false;
      },
      onPanUpdate: (d) {
        if (_done) return;
        _acc += d.delta;
        if (_acc.distance > 22) {
          _done = true;
          if (_acc.dx.abs() > _acc.dy.abs()) {
            widget.onSwipe(_acc.dx > 0 ? 1 : -1, 0);
          } else {
            widget.onSwipe(0, _acc.dy > 0 ? 1 : -1);
          }
        }
      },
      child: widget.child,
    );
  }
}

/// तीर वाले बटन (छोटे बच्चों के लिए स्वाइप से आसान)
class ArrowPad extends StatelessWidget {
  final void Function(int dx, int dy) onMove;
  final Color color;
  const ArrowPad({super.key, required this.onMove, this.color = const Color(0xFF7C4DFF)});

  Widget _btn(IconData icon, int dx, int dy) => Padding(
        padding: const EdgeInsets.all(3),
        child: SizedBox(
          width: 58,
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: color,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () => onMove(dx, dy),
            child: Icon(icon, size: 34, color: Colors.white),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _btn(Icons.keyboard_arrow_up_rounded, 0, -1),
      Row(mainAxisSize: MainAxisSize.min, children: [
        _btn(Icons.keyboard_arrow_left_rounded, -1, 0),
        const SizedBox(width: 58),
        _btn(Icons.keyboard_arrow_right_rounded, 1, 0),
      ]),
      _btn(Icons.keyboard_arrow_down_rounded, 0, 1),
    ]);
  }
}

/// ऊपर स्कोर दिखाने वाली गोल पट्टी
class ScorePill extends StatelessWidget {
  final String text;
  final Color color;
  const ScorePill(this.text, {super.key, this.color = const Color(0xFF7C4DFF)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(30)),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
    );
  }
}

/// खेल शुरू करने वाली बड़ी स्क्रीन
class StartPanel extends StatelessWidget {
  final String emoji, title, help;
  final int best;
  final VoidCallback onStart;
  final Color color;
  const StartPanel({
    super.key,
    required this.emoji,
    required this.title,
    required this.help,
    required this.onStart,
    this.best = 0,
    this.color = const Color(0xFF7C4DFF),
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 90)),
          Text(title, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(help, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, color: Colors.black54)),
          if (best > 0) ...[
            const SizedBox(height: 8),
            Text('🏅 सबसे अच्छा: $best', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 22),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size(220, 60), backgroundColor: color),
            onPressed: onStart,
            icon: const Icon(Icons.play_arrow_rounded, size: 32),
            label: const Text('शुरू करो', style: TextStyle(fontSize: 22)),
          ),
        ]),
      ),
    );
  }
}
