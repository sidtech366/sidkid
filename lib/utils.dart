import 'package:flutter/material.dart';

/// JSON से सुरक्षित तरीके से वैल्यू निकालने के छोटे helpers
String s(dynamic v) => v == null ? '' : v.toString();

List<Map<String, dynamic>> maps(dynamic v) {
  if (v is! List) return [];
  return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

List<String> strings(dynamic v) {
  if (v is! List) return [];
  return v.map((e) => e.toString()).toList();
}

int toInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  return int.tryParse(s(v)) ?? fallback;
}

Color hexColor(dynamic h, [Color fallback = const Color(0xFF7C4DFF)]) {
  var str = s(h).replaceAll('#', '').trim();
  if (str.length == 6) str = 'FF$str';
  final v = int.tryParse(str, radix: 16);
  return v == null ? fallback : Color(v);
}

Color lighten(Color c, [double t = 0.35]) => Color.lerp(c, Colors.white, t) ?? c;

/// दबाने पर हल्का सा छोटा होने वाला (bounce) बटन
class TapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const TapScale({super.key, required this.child, required this.onTap});

  @override
  State<TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<TapScale> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.94),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: widget.child,
      ),
    );
  }
}

/// रंगीन gradient कार्ड (कक्षा / विषय / पाठ के लिए)
class ColorCard extends StatelessWidget {
  final Color color;
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  final double emojiSize;

  const ColorCard({
    super.key,
    required this.color,
    required this.emoji,
    required this.title,
    this.subtitle = '',
    required this.onTap,
    this.trailing,
    this.emojiSize = 44,
  });

  @override
  Widget build(BuildContext context) {
    return TapScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            colors: [color, lighten(color)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: TextStyle(fontSize: emojiSize)),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            if (subtitle.isNotEmpty)
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 12),
      child: Text(
        text,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
      ),
    );
  }
}
