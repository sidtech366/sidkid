# 🦉 SidKid – खेल खेल में पढ़ाई

नर्सरी, LKG, UKG और कक्षा 1–5 के बच्चों के लिए Flutter ऐप (by SidTech 366)। बच्चे खुद पढ़ सकते हैं, मम्मी-पापा घर पर पढ़ा सकते हैं और टीचर क्लास में इस्तेमाल कर सकते हैं।

## 📁 रिपो में क्या कहाँ है

| फ़ोल्डर | काम |
|---|---|
| `lib/` | ऐप का कोड (स्प्लैश, होम, साइडबार, पाठ, क्विज़, ऐड, अपडेट) |
| `docs/` | **सारा कंटेंट**, जो GitHub Pages से ऐप में आता है |
| `docs/index.json` | कक्षाएँ, विषय, विकास कोना, टिप्स + `version` |
| `docs/config.json` | AdMob ऐड सेटिंग, शेयर लिंक, कंपनी की जानकारी |
| `docs/update.json` | अपडेट पॉपअप |
| `.github/workflows/build.yml` | अपने-आप APK बनाकर Releases में डालता है |
| `scripts/patch_android.py` | AdMob **App ID** यहाँ डालें |

## ✏️ नया पाठ जोड़ना (ऐप अपडेट की ज़रूरत नहीं)
1. `docs/classes/...` में JSON फ़ाइल खोलें और `lessons` में नया पाठ जोड़ें।
2. `docs/index.json` में `"version"` 1 बढ़ा दें (जैसे 1 → 2)।
3. कुछ मिनट बाद ऐप खोलने पर नया कंटेंट आ जाएगा।

पाठ के 3 प्रकार होते हैं:
- `"type": "cards"`: देखो और सुनो (`big`, `word`, `text`, `emoji`, `speak`, `say_after`)
- `"type": "quiz"`: खेलो और जीतो (`q`, `options`, `answer` = सही विकल्प का नंबर, जो 0 से गिना जाता है)
- `"type": "activity"`: करके सीखो (`intro`, `note`, `steps` → `text`, `emoji`, `seconds`)

## 💰 ऐड बदलना (ऐप अपडेट की ज़रूरत नहीं)
`docs/config.json` में यह हिस्सा बदलें:
```json
"ads": { "enabled": true, "banner_id": "...", "interstitial_id": "...", "interstitial_every": 3 }
```
- `enabled: false` करने पर सारे ऐड बंद हो जाएँगे।
- `interstitial_every`: कितने पाठ पूरे होने के बाद पूरी स्क्रीन वाला ऐड दिखे।
- ⚠️ AdMob की **App ID** (`~` वाली) `scripts/patch_android.py` में डालें। इसे बदलने के बाद नया APK बनाना पड़ता है।
- अभी Google की TEST IDs लगी हैं। AdMob में ऐप बनाकर अपनी असली IDs डालें।

## 🚀 नया अपडेट भेजना (पॉपअप वाला)
1. `pubspec.yaml` में version बढ़ाएँ: `1.0.0+1` → `1.0.1+2` (+ के बाद वाला नंबर ज़रूर बढ़ाएँ)।
2. Commit करें। GitHub Actions करीब 8–10 मिनट में नया APK बनाकर Releases में डाल देगा।
3. APK बनने के बाद `docs/update.json` में `latest_version_code` को वही नंबर करें (जैसे `2`) और `changelog` लिखें।
4. अब सभी यूज़र्स को ऐप खोलते ही **"नया अपडेट आया है"** पॉपअप दिखेगा। **"अभी अपडेट करें"** दबाते ही नया APK डाउनलोड होगा।
   - `"force_update": true` करने पर पॉपअप बंद नहीं होगा, यानी अपडेट करना ज़रूरी होगा।

## 🔐 साइनिंग key (बहुत ज़रूरी)
Settings → Secrets and variables → Actions में ये 2 secrets डालें: `KEYSTORE_BASE64` और `KEY_PASSWORD`।
इनके बिना हर APK अलग key से बनेगा और पुराने ऐप के ऊपर अपडेट install नहीं होगा।

## 🌐 डाउनलोड लिंक
- वेबपेज: https://sidtech366.github.io/sidkid/
- सीधा APK: https://github.com/sidtech366/sidkid/releases/latest/download/sidkid.apk

## 🌐 ऑनलाइन (iframe) गेम जोड़ना
`docs/webgames.json` खोलें और किसी section की `games` लिस्ट में यह जोड़ें:
```json
{"title":"गेम का नाम","emoji":"🎮","color":"#42A5F5","sub":"छोटी लाइन","url":"https://गेम-का-लिंक","landscape":true}
```
`url` की जगह `"iframe":"<iframe src=...></iframe>"` भी डाल सकते हैं। सेव करते ही गेम ऐप में दिखने लगेगा, ऐप अपडेट की ज़रूरत नहीं।
ध्यान दें: सिर्फ़ वही गेम डालें जिनकी साइट embed करने की अनुमति देती हो। गेम की साइट से बाहर के लिंक ऐप में नहीं खुलते।
