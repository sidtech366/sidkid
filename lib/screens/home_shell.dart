import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../games/games_tab.dart';
import '../services/ads_service.dart';
import '../services/content_service.dart';
import '../services/update_service.dart';
import '../utils.dart';
import 'grownup_screen.dart';
import 'subject_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) UpdateService.check(context);
    });
  }

  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeTab(onChanged: _refresh),
      const GamesTab(),
      const DevelopmentTab(),
      const ProgressTab(),
      GrownupScreen(onChanged: _refresh),
    ];
    const titles = ['SidKid 🦉', 'खेल 🎲', 'विकास कोना 🌱', 'मेरे सितारे ⭐', 'बड़ों के लिए 👨‍👩‍👧'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tab], style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              avatar: const Text('⭐'),
              label: Text('${ContentService.instance.totalStars}'),
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
      drawer: AppDrawer(
        onSelectTab: (i) => setState(() => _tab = i),
        onCheckUpdate: () => UpdateService.check(context, manual: true),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppBanner(),
          NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home_rounded), label: 'होम'),
              NavigationDestination(icon: Icon(Icons.sports_esports_rounded), label: 'खेल'),
              NavigationDestination(icon: Icon(Icons.self_improvement_rounded), label: 'विकास'),
              NavigationDestination(icon: Icon(Icons.star_rounded), label: 'सितारे'),
              NavigationDestination(icon: Icon(Icons.family_restroom_rounded), label: 'बड़ों के लिए'),
            ],
          ),
        ],
      ),
    );
  }
}

// ======================= होम टैब =======================
class HomeTab extends StatelessWidget {
  final VoidCallback onChanged;
  const HomeTab({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final cs = ContentService.instance;
    final index = cs.index;
    if (index == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('📶', style: TextStyle(fontSize: 64)),
              const Text(
                'पहली बार कंटेंट लाने के लिए इंटरनेट चालू करें',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  await cs.init();
                  onChanged();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('फिर से कोशिश करें'),
              ),
            ],
          ),
        ),
      );
    }

    final classes = maps(index['classes']);
    final dev = maps(index['development']);
    final notice = s(index['notice']);
    final name = cs.childName;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        // नमस्ते कार्ड
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(
              colors: [Color(0xFF7C4DFF), Color(0xFFB388FF)],
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'नमस्ते दोस्त! 👋' : 'नमस्ते $name! 👋',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'आज क्या नया सीखें?',
                      style: TextStyle(color: Colors.white70, fontSize: 17),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '⭐ ${cs.totalStars} सितारे   📘 ${cs.lessonsDone} पाठ पूरे',
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                  ],
                ),
              ),
              const Text('🦉', style: TextStyle(fontSize: 64)),
            ],
          ),
        ),
        if (notice.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 14),
            color: const Color(0xFFFFF3CD),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text('📢 $notice', style: const TextStyle(fontSize: 16)),
            ),
          ),
        const SectionTitle('📚 अपनी कक्षा चुनो'),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.95,
          children: classes
              .map(
                (c) => ColorCard(
                  color: hexColor(c['color']),
                  emoji: s(c['emoji']),
                  title: s(c['name']),
                  subtitle: s(c['sub']),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => ClassScreen(data: c)),
                    );
                    onChanged();
                  },
                ),
              )
              .toList(),
        ),
        if (dev.isNotEmpty) const SectionTitle('🌱 विकास कोना'),
        if (dev.isNotEmpty)
          SizedBox(
            height: 140,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dev.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final d = dev[i];
                return SizedBox(
                  width: 130,
                  child: ColorCard(
                    color: hexColor(d['color']),
                    emoji: s(d['emoji']),
                    title: s(d['name']),
                    emojiSize: 38,
                    onTap: () async {
                      await openSubject(context, d);
                      onChanged();
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ======================= विकास टैब =======================
class DevelopmentTab extends StatelessWidget {
  const DevelopmentTab({super.key});

  @override
  Widget build(BuildContext context) {
    final dev = maps(ContentService.instance.index?['development']);
    return GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 2,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: 0.92,
      children: dev
          .map(
            (d) => ColorCard(
              color: hexColor(d['color']),
              emoji: s(d['emoji']),
              title: s(d['name']),
              subtitle: s(d['sub']),
              onTap: () => openSubject(context, d),
            ),
          )
          .toList(),
    );
  }
}

// ======================= सितारे टैब =======================
class ProgressTab extends StatelessWidget {
  const ProgressTab({super.key});

  static const _badges = [
    [3, '🌱', 'नन्हा पौधा'],
    [10, '⭐', 'चमकता सितारा'],
    [25, '🚀', 'रॉकेट'],
    [50, '🏆', 'चैंपियन'],
    [100, '👑', 'ज्ञान का राजा'],
    [200, '🦉', 'ज्ञानी उल्लू'],
  ];

  @override
  Widget build(BuildContext context) {
    final cs = ContentService.instance;
    final total = cs.totalStars;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: const LinearGradient(colors: [Color(0xFFFFB74D), Color(0xFFFF8A65)]),
          ),
          child: Column(
            children: [
              const Text('⭐', style: TextStyle(fontSize: 64)),
              Text(
                '$total सितारे',
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              Text(
                '${cs.lessonsDone} पाठ पूरे किए',
                style: const TextStyle(fontSize: 18, color: Colors.white),
              ),
            ],
          ),
        ),
        const SectionTitle('🏅 मेरे बैज'),
        ..._badges.map((b) {
          final need = b[0] as int;
          final got = total >= need;
          return Card(
            child: ListTile(
              leading: Opacity(
                opacity: got ? 1 : 0.3,
                child: Text(b[1] as String, style: const TextStyle(fontSize: 36)),
              ),
              title: Text(b[2] as String, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              subtitle: Text(got ? 'मिल गया! 🎉' : '$need सितारे चाहिए'),
              trailing: got
                  ? const Icon(Icons.verified_rounded, color: Colors.green)
                  : const Icon(Icons.lock_rounded, color: Colors.black26),
            ),
          );
        }),
      ],
    );
  }
}

// ======================= साइडबार =======================
class AppDrawer extends StatelessWidget {
  final ValueChanged<int> onSelectTab;
  final VoidCallback onCheckUpdate;
  const AppDrawer({super.key, required this.onSelectTab, required this.onCheckUpdate});

  Future<void> _open(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final cs = ContentService.instance;
    final classes = maps(cs.index?['classes']);
    final company = cs.config['company'] is Map
        ? Map<String, dynamic>.from(cs.config['company'] as Map)
        : <String, dynamic>{};
    final shareUrl = s(cs.config['share_url']);

    void tab(int i) {
      Navigator.pop(context);
      onSelectTab(i);
    }

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFFF6FB5)]),
            ),
            child: const Row(
              children: [
                Text('🦉', style: TextStyle(fontSize: 54)),
                SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConfig.appName,
                      style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                    ),
                    Text(AppConfig.tagline, style: TextStyle(color: Colors.white70, fontSize: 16)),
                  ],
                ),
              ],
            ),
          ),
          ListTile(leading: const Icon(Icons.home_rounded), title: const Text('होम'), onTap: () => tab(0)),
          ExpansionTile(
            leading: const Icon(Icons.school_rounded),
            title: const Text('सभी कक्षाएँ'),
            children: classes
                .map(
                  (c) => ListTile(
                    contentPadding: const EdgeInsets.only(left: 32, right: 16),
                    leading: Text(s(c['emoji']), style: const TextStyle(fontSize: 24)),
                    title: Text(s(c['name'])),
                    onTap: () {
                      final nav = Navigator.of(context);
                      nav.pop();
                      nav.push(MaterialPageRoute<void>(builder: (_) => ClassScreen(data: c)));
                    },
                  ),
                )
                .toList(),
          ),
          ListTile(leading: const Icon(Icons.sports_esports_rounded), title: const Text('खेल (लूडो, साँप-सीढ़ी...)'), onTap: () => tab(1)),
          ListTile(
            leading: const Icon(Icons.self_improvement_rounded),
            title: const Text('विकास कोना'),
            onTap: () => tab(2),
          ),
          ListTile(leading: const Icon(Icons.star_rounded), title: const Text('मेरे सितारे'), onTap: () => tab(3)),
          ListTile(
            leading: const Icon(Icons.family_restroom_rounded),
            title: const Text('अभिभावक / शिक्षक'),
            onTap: () => tab(4),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.system_update_rounded),
            title: const Text('अपडेट जाँचें'),
            onTap: () {
              Navigator.pop(context);
              onCheckUpdate();
            },
          ),
          if (shareUrl.isNotEmpty)
            ListTile(
              leading: const Icon(Icons.share_rounded),
              title: const Text('ऐप शेयर करें'),
              onTap: () => _open(
                'https://wa.me/?text=${Uri.encodeComponent('बच्चों के लिए खेल खेल में पढ़ाई वाला ऐप SidKid 🦉\n$shareUrl')}',
              ),
            ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_rounded),
            title: const Text('प्राइवेसी पॉलिसी'),
            onTap: () => _open(AppConfig.privacyUrl),
          ),
          ListTile(
            leading: const Icon(Icons.info_rounded),
            title: const Text('हमारे बारे में'),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  title: Text(s(company['name']).isEmpty ? 'SidTech 366' : s(company['name'])),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (s(company['ceo']).isNotEmpty) Text('CEO: ${s(company['ceo'])}'),
                      if (s(company['phone']).isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _open('tel:${s(company['phone'])}'),
                          icon: const Icon(Icons.call),
                          label: Text(s(company['phone'])),
                        ),
                      if (s(company['email']).isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _open('mailto:${s(company['email'])}'),
                          icon: const Icon(Icons.email),
                          label: Text(s(company['email'])),
                        ),
                      if (s(company['website']).isNotEmpty)
                        TextButton.icon(
                          onPressed: () => _open(s(company['website'])),
                          icon: const Icon(Icons.language),
                          label: Text(s(company['website'])),
                        ),
                    ],
                  ),
                  actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ठीक है'))],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
