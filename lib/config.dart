/// ऐप की मुख्य सेटिंग्स
class AppConfig {
  static const String appName = 'SidKids';
  static const String tagline = 'खेल खेल में पढ़ाई';

  /// सारा कंटेंट GitHub से आता है (docs/ फ़ोल्डर)।
  /// पहला GitHub Pages, अगर वह न चले तो jsDelivr CDN।
  static const List<String> contentBases = [
    'https://sidtech366.github.io/sidkid/',
    'https://cdn.jsdelivr.net/gh/sidtech366/sidkid@main/docs/',
  ];

  static const String privacyUrl = 'https://sidtech366.github.io/sidkid/privacy.html';
}
