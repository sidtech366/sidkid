import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'content_service.dart';

/// AdMob ऐड — सारी सेटिंग docs/config.json से आती है,
/// इसलिए ऐप अपडेट किए बिना ऐड चालू/बंद या ID बदल सकते हैं।
/// बच्चों का ऐप है, इसलिए child-directed + G रेटिंग + non-personalized ऐड।
class AdsService {
  AdsService._();
  static final AdsService instance = AdsService._();

  bool _ready = false;
  InterstitialAd? _interstitial;
  int _counter = 0;

  Map<String, dynamic> get _cfg {
    final a = ContentService.instance.config['ads'];
    return a is Map ? Map<String, dynamic>.from(a) : <String, dynamic>{};
  }

  bool get enabled => _cfg['enabled'] == true;
  bool get ready => _ready;
  String get bannerId => (_cfg['banner_id'] ?? '').toString();
  String get interstitialId => (_cfg['interstitial_id'] ?? '').toString();
  int get interstitialEvery {
    final v = _cfg['interstitial_every'];
    return v is int ? v : 3;
  }

  static const AdRequest _request = AdRequest(nonPersonalizedAds: true);

  Future<void> init() async {
    if (!enabled || _ready) return;
    try {
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(
          tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
          tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
          maxAdContentRating: MaxAdContentRating.g,
        ),
      );
      await MobileAds.instance.initialize();
      _ready = true;
      _loadInterstitial();
    } catch (_) {}
  }

  void _loadInterstitial() {
    if (!enabled || !_ready || interstitialId.isEmpty) return;
    InterstitialAd.load(
      adUnitId: interstitialId,
      request: _request,
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitial = ad,
        onAdFailedToLoad: (error) => _interstitial = null,
      ),
    );
  }

  /// पाठ पूरा होने पर बुलाएँ — हर N पाठ के बाद एक ऐड
  void maybeShowInterstitial() {
    if (!enabled || !_ready) return;
    final every = interstitialEvery;
    if (every <= 0) return;
    _counter++;
    if (_counter % every != 0) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        _loadInterstitial();
      },
    );
    ad.show();
  }
}

/// नीचे दिखने वाला बैनर ऐड
class AppBanner extends StatefulWidget {
  const AppBanner({super.key});

  @override
  State<AppBanner> createState() => _AppBannerState();
}

class _AppBannerState extends State<AppBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    final ads = AdsService.instance;
    if (ads.enabled && ads.ready && ads.bannerId.isNotEmpty) {
      _ad = BannerAd(
        adUnitId: ads.bannerId,
        size: AdSize.banner,
        request: AdsService._request,
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            _ad = null;
          },
        ),
      )..load();
    }
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return SizedBox(
      width: ad.size.width.toDouble(),
      height: ad.size.height.toDouble(),
      child: AdWidget(ad: ad),
    );
  }
}
