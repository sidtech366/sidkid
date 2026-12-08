import 'package:flutter/material.dart';

import '../services/ads_service.dart';
import '../services/speaker.dart';
import '../utils.dart';
import 'balloon.dart';
import 'ludo.dart';
import 'math_race.dart';
import 'memory.dart';
import 'slide_puzzle.dart';
import 'snakes.dart';
import 'tictactoe.dart';

/// खेल खत्म → शाबाशी dialog, फिर (कभी-कभी) ऐड
Future<void> gameOver(BuildContext context, String emoji, String msg, {VoidCallback? onAgain}) async {
  Speaker.instance.say(msg);
  final again = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(emoji, style: const TextStyle(fontSize: 72)),
        const SizedBox(height: 8),
        Text(msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('बाहर जाएँ')),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('फिर से खेलें')),
      ],
    ),
  );
  AdsService.instance.maybeShowInterstitial();
  if (!context.mounted) return;
  if (again == true) {
    onAgain?.call();
  } else {
    Navigator.of(context).maybePop();
  }
}

class _Game {
  final String emoji, title, sub;
  final Color color;
  final Widget Function() page;
  const _Game(this.emoji, this.title, this.sub, this.color, this.page);
}

class GamesTab extends StatelessWidget {
  const GamesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final games = <_Game>[
      _Game('🎲', 'लूडो', '2-4 खिलाड़ी', const Color(0xFFE53935), () => const LudoGame()),
      _Game('🐍', 'साँप-सीढ़ी', 'पासा फेंको', const Color(0xFF43A047), () => const SnakesGame()),
      _Game('❌', 'X-O', 'कंप्यूटर से खेलो', const Color(0xFF1E88E5), () => const TicTacToeGame()),
      _Game('🧠', 'मेमोरी मैच', 'जोड़ी ढूँढो', const Color(0xFF8E24AA), () => const MemoryGame()),
      _Game('➕', 'गणित रेस', '60 सेकंड', const Color(0xFFFB8C00), () => const MathRaceGame()),
      _Game('🧩', 'स्लाइड पज़ल', '1 से 8 सजाओ', const Color(0xFF00897B), () => const SlidePuzzleGame()),
      _Game('🎈', 'गुब्बारा फोड़', 'अक्षर-अंक पहचानो', const Color(0xFFD81B60), () => const BalloonGame()),
    ];
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.95,
      ),
      itemCount: games.length,
      itemBuilder: (c, i) {
        final g = games[i];
        return ColorCard(
          color: g.color,
          emoji: g.emoji,
          title: g.title,
          subtitle: g.sub,
          emojiSize: 52,
          onTap: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => g.page())),
        );
      },
    );
  }
}
