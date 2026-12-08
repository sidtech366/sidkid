"""
GitHub Actions में `flutter create` के बाद Android फ़ाइलों को सेट करता है:
AdMob App ID, इंटरनेट परमिशन, ऐप का नाम, साइनिंग key, minSdk।

👉 असली AdMob App ID मिलने पर नीचे वाली लाइन बदलें (यह ID ऐप में पक्की जाती है,
   इसे बदलने के लिए नया APK बनाना पड़ता है। Banner/Interstitial ID docs/config.json में हैं)।
"""
import pathlib
import re

ADMOB_APP_ID = "ca-app-pub-3940256099942544~3347511713"  # Google की TEST App ID
APP_LABEL = "SidKids"

app = pathlib.Path("android/app")

# ---------- AndroidManifest.xml ----------
man = app / "src/main/AndroidManifest.xml"
m = man.read_text(encoding="utf-8")
if "android.permission.INTERNET" not in m:
    m = m.replace("<application", '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
m = re.sub(r'android:label="[^"]*"', f'android:label="{APP_LABEL}"', m, count=1)
if "com.google.android.gms.ads.APPLICATION_ID" not in m:
    m = m.replace(
        "</application>",
        f'    <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{ADMOB_APP_ID}"/>\n    </application>',
        1,
    )
if "TTS_SERVICE" not in m:
    queries = (
        "    <queries>\n"
        '        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>\n'
        '        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n'
        "    </queries>\n"
    )
    m = m.replace("</manifest>", queries + "</manifest>", 1)
man.write_text(m, encoding="utf-8")
print("Manifest patched")

# ---------- ProGuard/R8 rules (WorkManager/Room को हटने से बचाएँ — इसी से crash होता था) ----------
(app / "proguard-rules.pro").write_text(
    "-keep class androidx.work.** { *; }\n"
    "-keep class androidx.room.** { *; }\n"
    "-keep class * extends androidx.room.RoomDatabase { *; }\n"
    "-keep class androidx.startup.** { *; }\n"
    "-keep class com.google.android.gms.ads.** { *; }\n"
    "-keep class io.flutter.plugins.googlemobileads.** { *; }\n"
    "-keep class com.tundralabs.fluttertts.** { *; }\n"
    "-dontwarn androidx.work.**\n"
    "-dontwarn androidx.room.**\n",
    encoding="utf-8",
)
print("proguard-rules.pro written")

# ---------- build.gradle(.kts) ----------
kts = app / "build.gradle.kts"
groovy = app / "build.gradle"

if kts.exists():
    g = kts.read_text(encoding="utf-8")
    if "keystoreProperties" not in g:
        g = "import java.util.Properties\nimport java.io.FileInputStream\n\n" + g
        g = g.replace(
            "android {",
            'val keystoreProperties = Properties()\n'
            'val keystorePropertiesFile = rootProject.file("key.properties")\n'
            "if (keystorePropertiesFile.exists()) {\n"
            "    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n"
            "}\n\n"
            "android {",
            1,
        )
        g = re.sub(
            r"buildTypes\s*\{",
            "signingConfigs {\n"
            '        create("release") {\n'
            "            if (keystorePropertiesFile.exists()) {\n"
            '                keyAlias = keystoreProperties["keyAlias"] as String\n'
            '                keyPassword = keystoreProperties["keyPassword"] as String\n'
            '                storeFile = file(keystoreProperties["storeFile"] as String)\n'
            '                storePassword = keystoreProperties["storePassword"] as String\n'
            "            }\n"
            "        }\n"
            "    }\n\n"
            "    buildTypes {",
            g,
            count=1,
        )
        g = g.replace(
            'signingConfig = signingConfigs.getByName("debug")',
            'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")\n'
            '            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")',
        )
    g = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = maxOf(flutter.minSdkVersion, 23)", g)
    kts.write_text(g, encoding="utf-8")
    print("build.gradle.kts patched")
elif groovy.exists():
    g = groovy.read_text(encoding="utf-8")
    if "keystoreProperties" not in g:
        g = g.replace(
            "android {",
            "def keystoreProperties = new Properties()\n"
            "def keystorePropertiesFile = rootProject.file('key.properties')\n"
            "if (keystorePropertiesFile.exists()) {\n"
            "    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n"
            "}\n\n"
            "android {",
            1,
        )
        g = re.sub(
            r"buildTypes\s*\{",
            "signingConfigs {\n"
            "        release {\n"
            "            if (keystorePropertiesFile.exists()) {\n"
            "                keyAlias keystoreProperties['keyAlias']\n"
            "                keyPassword keystoreProperties['keyPassword']\n"
            "                storeFile file(keystoreProperties['storeFile'])\n"
            "                storePassword keystoreProperties['storePassword']\n"
            "            }\n"
            "        }\n"
            "    }\n\n"
            "    buildTypes {",
            g,
            count=1,
        )
        g = g.replace(
            "signingConfig = signingConfigs.debug",
            "signingConfig = keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug",
        ).replace(
            "signingConfig signingConfigs.debug",
            "signingConfig keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug",
        )
    g = re.sub(r"minSdk(Version)?\s*=?\s*flutter\.minSdkVersion", "minSdkVersion Math.max(flutter.minSdkVersion, 23)", g)
    groovy.write_text(g, encoding="utf-8")
    print("build.gradle patched")
else:
    raise SystemExit("build.gradle नहीं मिला")
