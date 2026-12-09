import 'package:flutter/material.dart';

class _Stroke {
  final List<Offset> pts = [];
  final Color color;
  final double width;
  _Stroke(this.color, this.width);
}

class DrawingGame extends StatefulWidget {
  const DrawingGame({super.key});

  @override
  State<DrawingGame> createState() => _DrawingGameState();
}

class _DrawingGameState extends State<DrawingGame> {
  static const _palette = [
    Colors.black, Colors.red, Colors.orange, Colors.yellow, Colors.green, Colors.teal,
    Colors.blue, Colors.indigo, Colors.purple, Colors.pink, Colors.brown, Colors.grey,
  ];
  static const _stencils = ['', '🐘', '🦋', '🌳', '🏠', '🐟', '🚗', '🌻', '🐱', '⭐'];
  final _strokes = <_Stroke>[];
  Color _color = Colors.red;
  double _width = 10;
  bool _eraser = false;
  int _stencil = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('चित्र बनाओ 🎨', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(
            tooltip: 'पीछे',
            onPressed: _strokes.isEmpty ? null : () => setState(_strokes.removeLast),
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(tooltip: 'सब मिटाओ', onPressed: () => setState(_strokes.clear), icon: const Icon(Icons.delete_outline_rounded)),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(children: [
                if (_stencil > 0)
                  Positioned.fill(
                    child: Center(
                      child: Opacity(
                        opacity: 0.18,
                        child: FittedBox(child: Text(_stencils[_stencil], style: const TextStyle(fontSize: 300))),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: GestureDetector(
                    onPanStart: (d) => setState(() {
                      _strokes.add(_Stroke(_eraser ? Colors.white : _color, _eraser ? _width * 2.5 : _width)..pts.add(d.localPosition));
                    }),
                    onPanUpdate: (d) => setState(() => _strokes.last.pts.add(d.localPosition)),
                    child: CustomPaint(painter: _DrawPainter(_strokes)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        SizedBox(
          height: 54,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), children: [
            for (final c in _palette)
              GestureDetector(
                onTap: () => setState(() {
                  _color = c;
                  _eraser = false;
                }),
                child: Container(
                  width: 42,
                  height: 42,
                  margin: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(color: (!_eraser && _color == c) ? Colors.black : Colors.white, width: 4),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
                  ),
                ),
              ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
          child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 6, children: [
            for (final w in [5.0, 10.0, 18.0])
              ChoiceChip(
                label: Icon(Icons.circle, size: w + 4),
                selected: _width == w && !_eraser,
                onSelected: (_) => setState(() {
                  _width = w;
                  _eraser = false;
                }),
              ),
            ChoiceChip(label: const Text('🧽 रबर'), selected: _eraser, onSelected: (_) => setState(() => _eraser = !_eraser)),
            ActionChip(
              label: Text(_stencil == 0 ? '🖼️ चित्र पर रंगो' : '🖼️ ${_stencils[_stencil]} बदलो'),
              onPressed: () => setState(() => _stencil = (_stencil + 1) % _stencils.length),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _DrawPainter extends CustomPainter {
  final List<_Stroke> strokes;
  _DrawPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final p = Paint()
        ..color = s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (s.pts.length == 1) {
        canvas.drawCircle(s.pts.first, s.width / 2, p..style = PaintingStyle.fill);
        continue;
      }
      final path = Path()..moveTo(s.pts.first.dx, s.pts.first.dy);
      for (final o in s.pts.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
