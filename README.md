# হিসাব সাথী

ব্যক্তিগত দেনা-পাওনার হিসাব রাখার অ্যান্ড্রয়েড অ্যাপ। Flutter, অফলাইন-ফার্স্ট (SQLite), চাইলে অনলাইন ব্যাকআপ ও সিঙ্ক।

- সাইট ও ডাউনলোড: https://hisabsathibd.vercel.app
- ওয়েব অ্যাপ (iPhone, কম্পিউটার): https://hisabsathiweb.vercel.app — iPhone-এ Safari-র শেয়ার মেনু থেকে "Home Screen-এ যোগ করুন"
- সার্ভার (API): [sofolitltd/hisab-sathi-api](https://github.com/sofolitltd/hisab-sathi-api)

## সুবিধা
- পাওনা ও দেনার আলাদা খাতা, বাকি/জমার লেনদেন
- মেয়াদ ও রিমাইন্ডার নোটিফিকেশন, প্রতিদিন সকাল ৯টায় সারাংশ
- এক ট্যাপে কল ও তাগাদা এসএমএস
- রিপোর্ট ও পরিসংখ্যান
- ভয়েস: বাকির কথা বাংলায় শোনা (`flutter_tts`), আর বলে লেখা — সার্চ, টাকার অঙ্ক, নোট ও নাম (`speech_to_text`)
- ফোন নাম্বার + ৫ ডিজিটের PIN লগইন
- অফলাইনে চলে; ইন্টারনেট থাকলে সার্ভারে ব্যাকআপ ও সিঙ্ক

## ফন্ট (বিল্ডের আগে একবার)
অ্যাপের ফন্ট **Li Ador Noirrit** ([lipighor.com](https://lipighor.com))। এর লাইসেন্সে
ফন্ট ফাইল আপলোড/বিতরণ নিষেধ, তাই ফাইলগুলো গিটে নেই। নিজের ডাউনলোড করা কপি থেকে:
```bash
S=~/Downloads/LiAdorNoirritMultiweight/Unicode
for w in Light Regular SemiBold Bold; do
  cp "$S/Li Ador Noirrit $w.ttf" assets/fonts/LiAdorNoirrit-$w.ttf
done
```
আইকন Phosphor Icons (MIT) — ফন্ট [assets/fonts/phosphor](assets/fonts/phosphor)-এ গিটেই আছে।

## ডিজাইন সিস্টেম
Material 3 Expressive। আইকন শুধু [AppIcons](lib/core/design/app_icons.dart) থেকে, মাপ
(লেখার আকার, কোণার বাঁক, ফাঁকা) [tokens.dart](lib/core/design/tokens.dart) থেকে, সাধারণ
উইজেট [components.dart](lib/core/design/components.dart)-এ, থিম
[theme.dart](lib/core/theme/theme.dart)-এ। স্ক্রিনে `Icons.…`, `fontSize: 13`,
`BorderRadius.circular(14)`, `EdgeInsets.all(16)` বা `SizedBox(height: 8)` লিখলে
`flutter test` ফেল করবে। ডায়ালগের বাটন `DialogButtons` দিয়ে (আসল কাজ ওপরে, বড় "বাতিল"
নিচে), টাকার ঘরে অন্য ঘরের মতোই শুধু আইকন (`AppIcons.amount`, ভেতরে আলাদা ৳ নয়), লেখা `amountTextStyle` (অন্য ঘরের সমান মাপ)
([design_system_test.dart](test/design_system_test.dart))।

## চালানো
```bash
make run-e-l  # এমুলেটরে, লোকাল সার্ভার দিয়ে (http://10.0.2.2:8080)
make run-e-p  # এমুলেটরে, সরাসরি লাইভ API (hisabsathibd.vercel.app) দিয়ে
make run-r-l  # আসল ফোনে, লোকাল সার্ভার দিয়ে (Mac-এর LAN IP, ঐচ্ছিক: DEVICE=<id>)
make run-r-p  # আসল ফোনে, সরাসরি লাইভ API দিয়ে — লোকাল সার্ভার লাগে না (ঐচ্ছিক: DEVICE=<id>)
make run      # লোকাল API সার্ভার চালু (../hisab-sathi-api দরকার)
```

সার্ভারের ঠিকানা বদলাতে: `flutter run --dart-define=API_URL=https://...`
রিলিজ বিল্ডে ডিফল্ট ঠিকানা [lib/core/config.dart](lib/core/config.dart)-এ।

## ওয়েব
```bash
make web          # WebAssembly বিল্ড -> build/web (পুরোনো ব্রাউজারে নিজে থেকে JavaScript)
make web-run      # Chrome-এ, লোকাল সার্ভার দিয়ে
make web-deploy   # বিল্ড করে hisabsathiweb.vercel.app-এ তোলা
```
ওয়েবে রিমাইন্ডার নোটিফিকেশন, কন্টাক্ট থেকে নেওয়া আর বলে লেখা নেই। ব্রাউজার অনেকদিন না খুললে ডাটা মুছে দিতে পারে, তাই লগইন করে সিঙ্ক চালু রাখা জরুরি।

## রিলিজ বিল্ড
`android/key.properties` (গিটে নেই) আর কীস্টোর থাকতে হবে, নইলে ডিবাগ কী দিয়ে সাইন হয়।

```bash
flutter build apk --release --split-per-abi
```

এরপর ভার্সন ট্যাগ (`vX.Y.Z`) দিয়ে GitHub Releases-এ APK আপলোড করা হয়।
