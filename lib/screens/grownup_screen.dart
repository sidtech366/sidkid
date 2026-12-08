import 'dart:math';

import 'package:flutter/material.dart';

import '../services/content_service.dart';
import '../utils.dart';

/// अभिभावक / शिक्षक सेक्शन — "पेरेंट गेट" (गणित का सवाल) के पीछे,
/// ताकि बच्चा गलती से यहाँ न आए।
class GrownupScreen extends StatefulWidget {
  final VoidCallback onChanged;
  const GrownupScreen({super.key, required this.onChanged});

  @override
  State<GrownupScreen> createState() => _GrownupScreenState();
}

class _GrownupScreenState extends State<GrownupScreen> {
  static bool _unlocked = false;
  final _rand = Random();
  late int _a;
  late int _b;
  final _answer = TextEditingController();
  final _name = TextEditingController(text: ContentService.instance.childName);

  @override
  void initState() {
    super.initState();
    _newQuestion();
  }

  void _newQuestion() {
    _a = 6 + _rand.nextInt(9);
    _b = 3 + _rand.nextInt(7);
    _answer.clear();
  }

  @override
  void dispose() {
    _answer.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) return _gate();
    final index = ContentService.instance.index;
    final parentTips = strings(index?['parent_tips']);
    final teacherTips = strings(index?['teacher_tips']);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('👶 बच्चे का नाम', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                          hintText: 'जैसे: आरव',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () async {
                        await ContentService.instance.setChildName(_name.text);
                        widget.onChanged();
                        if (!context.mounted) return;
                        FocusScope.of(context).unfocus();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('✅ नाम सेव हो गया')),
                        );
                      },
                      child: const Text('सेव'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          color: const Color(0xFFE8F5E9),
          child: ListTile(
            leading: const Text('📊', style: TextStyle(fontSize: 34)),
            title: Text(
              '${ContentService.instance.lessonsDone} पाठ पूरे • ⭐ ${ContentService.instance.totalStars} सितारे',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            subtitle: const Text('बच्चे की प्रगति'),
          ),
        ),
        if (parentTips.isNotEmpty) ...[
          const SectionTitle('👨‍👩‍👧 घर पर कैसे पढ़ाएँ'),
          ...parentTips.map(_tip),
        ],
        if (teacherTips.isNotEmpty) ...[
          const SectionTitle('👩‍🏫 शिक्षकों के लिए'),
          ...teacherTips.map(_tip),
        ],
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _unlocked = false;
            _newQuestion();
          }),
          icon: const Icon(Icons.lock_rounded),
          label: const Text('लॉक करें (बच्चा मोड)'),
        ),
      ],
    );
  }

  Widget _tip(String t) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text('✔️ $t', style: const TextStyle(fontSize: 16, height: 1.4)),
        ),
      );

  Widget _gate() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Text('🔒', style: TextStyle(fontSize: 64)),
            const Text(
              'यह हिस्सा मम्मी-पापा और टीचर के लिए है',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            Text('$_a × $_b = ?', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            SizedBox(
              width: 160,
              child: TextField(
                controller: _answer,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 26),
                decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'उत्तर'),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (int.tryParse(_answer.text.trim()) == _a * _b) {
                  FocusScope.of(context).unfocus();
                  setState(() => _unlocked = true);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('❌ गलत उत्तर, फिर से कोशिश करें')),
                  );
                  setState(_newQuestion);
                }
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Text('खोलें', style: TextStyle(fontSize: 20)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
