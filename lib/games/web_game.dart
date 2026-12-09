import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/ads_service.dart';
import '../services/content_service.dart';
import '../utils.dart';

/// इंटरनेट वाला गेम (url या iframe कोड) ऐप के अंदर खोलता है।
/// बच्चों की सुरक्षा: गेम की साइट से बाहर के लिंक (विज्ञापन/दूसरी साइट) नहीं खुलते।
class WebGameScreen extends StatefulWidget {
  final Map<String, dynamic> game;
  const WebGameScreen({super.key, required this.game});

  @override
  State<WebGameScreen> createState() => _WebGameScreenState();
}

class _WebGameScreenState extends State<WebGameScreen> {
  late final WebViewController _c;
  int _progress = 0;
  bool _error = false;
  String _host = '';

  bool get _landscape => widget.game['landscape'] == true;

  @override
  void initState() {
    super.initState();
    if (_landscape) {
      SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    }
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
        onWebResourceError: (e) {
          if ((e.isForMainFrame ?? false) && mounted) setState(() => _error = true);
        },
        onNavigationRequest: (r) {
          if (!r.isMainFrame) return NavigationDecision.navigate;
          final u = Uri.tryParse(r.url);
          if (u == null) return NavigationDecision.prevent;
          if (u.scheme == 'about' || u.scheme == 'data') return NavigationDecision.navigate;
          if (_host.isEmpty || u.host == _host || u.host.endsWith('.$_host')) return NavigationDecision.navigate;
          return NavigationDecision.prevent;
        },
      ));
    _load();
  }

  void _load() {
    setState(() {
      _error = false;
      _progress = 0;
    });
    final url = s(widget.game['url']);
    final iframe = s(widget.game['iframe']);
    if (url.isNotEmpty) {
      _host = Uri.parse(url).host;
      _c.loadRequest(Uri.parse(url));
    } else if (iframe.isNotEmpty) {
      final m = RegExp(r'''src=["']([^"']+)["']''').firstMatch(iframe);
      _host = m == null ? '' : (Uri.tryParse(m.group(1)!)?.host ?? '');
      _c.loadHtmlString('''<!DOCTYPE html><html><head>
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>html,body{margin:0;padding:0;width:100%;height:100%;background:#000;overflow:hidden}
iframe{border:0;position:absolute;top:0;left:0;width:100%!important;height:100%!important}</style>
</head><body>$iframe</body></html>''', baseUrl: _host.isEmpty ? null : 'https://$_host/');
    } else {
      _error = true;
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    AdsService.instance.maybeShowInterstitial();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          Positioned.fill(child: WebViewWidget(controller: _c)),
          if (_progress < 100 && !_error)
            Positioned.fill(
              child: Container(
                color: hexColor(widget.game['color'], Colors.indigo),
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(s(widget.game['emoji']), style: const TextStyle(fontSize: 80)),
                    Text(s(widget.game['title']),
                        style: const TextStyle(fontSize: 26, color: Colors.white, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 220,
                      child: LinearProgressIndicator(
                        value: _progress == 0 ? null : _progress / 100,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(10),
                        backgroundColor: Colors.white30,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text('खेल खुल रहा है... (इंटरनेट चाहिए)', style: TextStyle(color: Colors.white70)),
                  ]),
                ),
              ),
            ),
          if (_error)
            Positioned.fill(
              child: Container(
                color: Colors.white,
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('📶', style: TextStyle(fontSize: 70)),
                    const Text('खेल नहीं खुल पाया', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
                    const Text('इंटरनेट चालू करके फिर कोशिश करो'),
                    const SizedBox(height: 16),
                    FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('फिर से')),
                  ]),
                ),
              ),
            ),
          Positioned(
            top: 6,
            left: 6,
            child: Material(
              color: Colors.black45,
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// खेल टैब में "ऑनलाइन खेल" वाला हिस्सा (लिस्ट GitHub के docs/webgames.json से आती है)
class OnlineGamesSection extends StatefulWidget {
  const OnlineGamesSection({super.key});

  @override
  State<OnlineGamesSection> createState() => _OnlineGamesSectionState();
}

class _OnlineGamesSectionState extends State<OnlineGamesSection> {
  late final Future<Map<String, dynamic>?> _f = ContentService.instance.loadFresh('webgames.json');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _f,
      builder: (c, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
        }
        final secs = maps(snap.data?['sections']);
        if (secs.isEmpty) return const SizedBox.shrink();
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final sec in secs) ...[
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 4, left: 4),
              child: Text('${s(sec['title'])}  🌐', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
            ),
            SizedBox(
              height: 172,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 6),
                itemCount: maps(sec['games']).length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (c, i) {
                  final g = maps(sec['games'])[i];
                  return SizedBox(
                    width: 132,
                    child: ColorCard(
                      color: hexColor(g['color']),
                      emoji: s(g['emoji']),
                      title: s(g['title']),
                      subtitle: s(g['sub']),
                      emojiSize: 40,
                      onTap: () => Navigator.push(c, MaterialPageRoute<void>(builder: (_) => WebGameScreen(game: g))),
                    ),
                  );
                },
              ),
            ),
          ],
        ]);
      },
    );
  }
}
