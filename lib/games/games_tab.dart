import 'package:flutter/material.dart';

import '../services/ads_service.dart';
import '../services/speaker.dart';
import '../utils.dart';
import 'balloon.dart';
import 'bricks.dart';
import 'catch_fruit.dart';
import 'connect4.dart';
import 'count_game.dart';
import 'drawing.dart';
import 'flappy.dart';
import 'game2048.dart';
import 'ludo.dart';
import 'math_race.dart';
import 'maze.dart';
import 'memory.dart';
import 'odd_one.dart';
import 'simon.dart';
import 'slide_puzzle.dart';
import 'snake_game.dart';
import 'snakes.dart';
import 'spell.dart';
import 'sudoku4.dart';
import 'tictactoe.dart';
import 'web_game.dart';
import 'whack.dart';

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
    final sections = <(String, List<_Game>)>[
      ('🎲 बोर्ड गेम', [
        _Game('🎲', 'लूडो', '2-4 खिलाड़ी', const Color(0xFFE53935), () => const LudoGame()),
        _Game('🐍', 'साँप-सीढ़ी', 'पासा फेंको', const Color(0xFF43A047), () => const SnakesGame()),
        _Game('❌', 'X-O', 'कंप्यूटर से खेलो', const Color(0xFF1E88E5), () => const TicTacToeGame()),
        _Game('🔴', 'चार मिलाओ', 'लाइन में 4 गोटियाँ', const Color(0xFF3949AB), () => const Connect4Game()),
      ]),
      ('⚡ एक्शन', [
        _Game('🐤', 'उड़ती चिड़िया', 'पाइपों से बचो', const Color(0xFF039BE5), () => const FlappyGame()),
        _Game('🐉', 'साँप खेल', 'फल खाओ, लंबे बनो', const Color(0xFF2E7D32), () => const SnakeGame()),
        _Game('🧺', 'फल पकड़ो', 'बम से बचो', const Color(0xFFFB8C00), () => const CatchFruitGame()),
        _Game('🧱', 'ईंट तोड़ो', 'गेंद और पैडल', const Color(0xFF283593), () => const BricksGame()),
        _Game('🐭', 'चूहा पकड़ो', '30 सेकंड', const Color(0xFF6D4C41), () => const WhackGame()),
        _Game('🎈', 'गुब्बारा फोड़', 'अक्षर-अंक पहचानो', const Color(0xFFD81B60), () => const BalloonGame()),
      ]),
      ('🧠 दिमागी खेल', [
        _Game('🔢', '2048', 'नंबर मिलाओ', const Color(0xFF7E57C2), () => const Game2048()),
        _Game('🌈', 'रंग याद रखो', 'याददाश्त बढ़ाओ', const Color(0xFF546E7A), () => const SimonGame()),
        _Game('🧠', 'मेमोरी मैच', 'जोड़ी ढूँढो', const Color(0xFF8E24AA), () => const MemoryGame()),
        _Game('🌀', 'भूल-भुलैया', 'रास्ता ढूँढो', const Color(0xFFF4511E), () => const MazeGame()),
        _Game('🧩', 'मिनी सुडोकू', '4×4 पहेली', const Color(0xFF3F51B5), () => const Sudoku4Game()),
        _Game('🔲', 'स्लाइड पज़ल', '1 से 8 सजाओ', const Color(0xFF00897B), () => const SlidePuzzleGame()),
        _Game('🔍', 'अलग कौन?', 'ध्यान से देखो', const Color(0xFF5C6BC0), () => const OddOneGame()),
      ]),
      ('📚 खेल-खेल में पढ़ाई', [
        _Game('➕', 'गणित रेस', '60 सेकंड', const Color(0xFFEF6C00), () => const MathRaceGame()),
        _Game('🔤', 'शब्द बनाओ', 'English spelling', const Color(0xFFE64A19), () => const SpellGame()),
        _Game('🍎', 'गिनो और बताओ', 'नर्सरी-LKG', const Color(0xFF1976D2), () => const CountGame()),
      ]),
      ('🎨 रचनात्मक', [
        _Game('🎨', 'चित्र बनाओ', 'रंग भरो, ड्रॉ करो', const Color(0xFFC2185B), () => const DrawingGame()),
      ]),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        const OnlineGamesSection(),
        for (final (title, games) in sections) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 10, left: 4),
            child: Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.05,
            ),
            itemCount: games.length,
            itemBuilder: (c, i) {
              final g = games[i];
              return ColorCard(
                color: g.color,
                emoji: g.emoji,
                title: g.title,
                subtitle: g.sub,
                emojiSize: 48,
                onTap: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => g.page())),
              );
            },
          ),
        ],
      ],
    );
  }
}
