import 'package:flutter/material.dart';

import '../config.dart';
import '../services/ads_service.dart';
import '../services/content_service.dart';
import 'home_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    // कंटेंट लोड और कम से कम 1.8 सेकंड स्प्लैश — दोनों साथ-साथ
    await Future.wait<void>([
      ContentService.instance.init(),
      Future<void>.delayed(const Duration(milliseconds: 1800)),
    ]);
    try {
      await AdsService.instance.init().timeout(const Duration(seconds: 3));
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (context, a, b) => const HomeShell(),
        transitionsBuilder: (context, a, b, child) => FadeTransition(opacity: a, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF7C4DFF), Color(0xFFFF6FB5), Color(0xFFFFB74D)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 3),
              ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1.08).animate(
                  CurvedAnimation(parent: _c, curve: Curves.easeInOut),
                ),
                child: Container(
                  width: 150,
                  height: 150,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Text('🦉', style: TextStyle(fontSize: 86)),
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                AppConfig.appName,
                style: TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
              const Text(
                AppConfig.tagline,
                style: TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'नर्सरी • LKG • UKG • कक्षा 1 से 5',
                style: TextStyle(fontSize: 15, color: Colors.white70),
              ),
              const Spacer(flex: 3),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
              ),
              const SizedBox(height: 18),
              const Text('by SidTech 366', style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
