import 'package:flutter/widgets.dart';

/// পুরো অ্যাপের একমাত্র আইকন তালিকা — Phosphor আইকন, অর্থ অনুযায়ী নাম।
///
/// নিয়ম:
/// * কোনো স্ক্রিনে সরাসরি `Icons.…` বা `PhosphorIcons…` লিখবেন না — এখান
///   থেকে নিন। একই অর্থের জন্য সবসময় একই আইকন (যেমন "তারিখ" সবখানে
///   [date]), তাই অ্যাপ জুড়ে চেহারা এক থাকে। `test/design_system_test.dart`
///   এটা যাচাই করে।
/// * সাধারণ অবস্থায় Regular স্টাইল ([_line]); বাছাই করা/সক্রিয় অবস্থায়
///   (নিচের বারের ট্যাব, টিক চিহ্ন) Fill ([_solid])। প্রতিটা লাইনের শেষে
///   মন্তব্যে Phosphor-এর আসল নাম লেখা আছে।
/// * নতুন আইকন লাগলে আগে দেখুন একই অর্থের কিছু আছে কি না; না থাকলে
///   অর্থভিত্তিক নাম দিয়ে এখানে যোগ করুন।
abstract final class AppIcons {
  // ── সাধারণ কাজ ─────────────────────────────────────────────
  static const IconData add = IconData(0xe3d4, fontFamily: _line); // plus
  static const IconData close = IconData(0xe4f6, fontFamily: _line); // x
  static const IconData check = IconData(0xe182, fontFamily: _line); // check
  static const IconData edit = IconData(
    0xe3b4,
    fontFamily: _line,
  ); // pencilSimple
  static const IconData delete = IconData(0xe4a6, fontFamily: _line); // trash
  static const IconData search = IconData(
    0xe30c,
    fontFamily: _line,
  ); // magnifyingGlass
  static const IconData searchOff = IconData(
    0xe30e,
    fontFamily: _line,
  ); // magnifyingGlassMinus
  static const IconData filter = IconData(
    0xe434,
    fontFamily: _line,
  ); // slidersHorizontal
  static const IconData share = IconData(
    0xe408,
    fontFamily: _line,
  ); // shareNetwork
  static const IconData print = IconData(0xe3dc, fontFamily: _line); // printer
  static const IconData speak = IconData(
    0xe44a,
    fontFamily: _line,
  ); // speakerHigh
  static const IconData mic = IconData(0xe326, fontFamily: _line); // microphone
  static const IconData fitScreen = IconData(
    0xe1d0,
    fontFamily: _line,
  ); // cornersOut

  // ── দিক / নেভিগেশন ─────────────────────────────────────────
  static const IconData chevronRight = IconData(
    0xe13a,
    fontFamily: _line,
  ); // caretRight
  static const IconData chevronLeft = IconData(
    0xe138,
    fontFamily: _line,
  ); // caretLeft
  static const IconData expandMore = IconData(
    0xe136,
    fontFamily: _line,
  ); // caretDown
  static const IconData expandLess = IconData(
    0xe13c,
    fontFamily: _line,
  ); // caretUp
  static const IconData arrowUp = IconData(
    0xe08e,
    fontFamily: _line,
  ); // arrowUp
  static const IconData arrowDown = IconData(
    0xe03e,
    fontFamily: _line,
  ); // arrowDown

  // ── টাকার লেনদেন ───────────────────────────────────────────
  /// দিলাম / বাকি — টাকা বাইরে যাচ্ছে।
  static const IconData gave = IconData(
    0xe092,
    fontFamily: _line,
  ); // arrowUpRight

  /// পেলাম / জমা — টাকা ভেতরে আসছে।
  static const IconData got = IconData(
    0xe040,
    fontFamily: _line,
  ); // arrowDownLeft
  static const IconData sale = IconData(
    0xed80,
    fontFamily: _line,
  ); // cashRegister
  static const IconData income = IconData(
    0xea04,
    fontFamily: _line,
  ); // piggyBank
  static const IconData expense = IconData(
    0xe3ec,
    fontFamily: _line,
  ); // receipt
  static const IconData ledger = IconData(0xe68a, fontFamily: _line); // wallet
  static const IconData khata = IconData(0xe34e, fontFamily: _line); // notebook
  static const IconData product = IconData(
    0xe390,
    fontFamily: _line,
  ); // package
  static const IconData category = IconData(0xe478, fontFamily: _line); // tag
  static const IconData discount = IconData(
    0xe3b6,
    fontFamily: _line,
  ); // percent
  /// টাকার অঙ্কের ঘর — অন্য ঘরের আইকনের মতোই, ভেতরে আলাদা ৳ নেই।
  static const IconData amount = IconData(0xe588, fontFamily: _line); // money
  static const IconData price = IconData(0xe78e, fontFamily: _line); // coins
  static const IconData profit = IconData(0xe4ae, fontFamily: _line); // trendUp
  static const IconData fullAmount = IconData(
    0xe53a,
    fontFamily: _line,
  ); // checks

  /// লেনদেনের পুরো তালিকা ("বিস্তারিত দেখুন")।
  static const IconData transactions = IconData(
    0xe2f2,
    fontFamily: _line,
  ); // listBullets

  // ── রিপোর্ট ────────────────────────────────────────────────
  /// আয়-ব্যয় রিপোর্ট।
  static const IconData report = IconData(
    0xe156,
    fontFamily: _line,
  ); // chartLineUp

  /// দেনা-পাওনার পরিসংখ্যান, মাসিক চার্ট।
  static const IconData chart = IconData(0xe150, fontFamily: _line); // chartBar
  static const IconData breakdown = IconData(
    0xeaa6,
    fontFamily: _line,
  ); // chartDonut
  static const IconData ranking = IconData(
    0xed62,
    fontFamily: _line,
  ); // ranking
  static const IconData dailyReport = IconData(
    0xe712,
    fontFamily: _line,
  ); // calendarCheck

  // ── সময় / তারিখ / রিমাইন্ডার ───────────────────────────────
  static const IconData date = IconData(
    0xe10a,
    fontFamily: _line,
  ); // calendarBlank

  /// কিস্তি বা বারবার আসা তারিখ।
  static const IconData recurring = IconData(
    0xe7b4,
    fontFamily: _line,
  ); // calendarDots
  static const IconData time = IconData(0xe19a, fontFamily: _line); // clock
  static const IconData history = IconData(
    0xe1a0,
    fontFamily: _line,
  ); // clockCounterClockwise
  static const IconData alarm = IconData(0xe006, fontFamily: _line); // alarm
  static const IconData alarmOff = IconData(
    0xe0d2,
    fontFamily: _line,
  ); // bellSimpleSlash
  static const IconData reminder = IconData(
    0xe5e8,
    fontFamily: _line,
  ); // bellRinging
  static const IconData reminderOff = IconData(
    0xe0d4,
    fontFamily: _line,
  ); // bellSlash
  static const IconData morning = IconData(0xe472, fontFamily: _line); // sun
  static const IconData night = IconData(0xe330, fontFamily: _line); // moon

  // ── মানুষ / যোগাযোগ ────────────────────────────────────────
  static const IconData person = IconData(0xe4c2, fontFamily: _line); // user
  static const IconData personAdd = IconData(
    0xe4d0,
    fontFamily: _line,
  ); // userPlus
  static const IconData people = IconData(0xe4d6, fontFamily: _line); // users
  static const IconData family = IconData(
    0xe68e,
    fontFamily: _line,
  ); // usersThree
  static const IconData contacts = IconData(
    0xe6f8,
    fontFamily: _line,
  ); // addressBook
  static const IconData call = IconData(0xe3b8, fontFamily: _line); // phone
  static const IconData addCall = IconData(
    0xec56,
    fontFamily: _line,
  ); // phonePlus
  static const IconData sms = IconData(0xe17a, fontFamily: _line); // chatText
  static const IconData note = IconData(0xe348, fontFamily: _line); // note
  static const IconData location = IconData(
    0xe316,
    fontFamily: _line,
  ); // mapPin

  // ── ব্যবহারকারীর ধরন ───────────────────────────────────────
  static const IconData userType = IconData(
    0xe6f6,
    fontFamily: _line,
  ); // identificationBadge
  static const IconData shop = IconData(
    0xe470,
    fontFamily: _line,
  ); // storefront
  static const IconData job = IconData(0xe0ee, fontFamily: _line); // briefcase
  static const IconData student = IconData(
    0xe62c,
    fontFamily: _line,
  ); // graduationCap

  // ── অবস্থা ─────────────────────────────────────────────────
  static const IconData info = IconData(0xe2ce, fontFamily: _line); // info
  static const IconData error = IconData(
    0xe4e2,
    fontFamily: _line,
  ); // warningCircle
  static const IconData overdue = IconData(
    0xe4e0,
    fontFamily: _line,
  ); // warning
  static const IconData allClear = IconData(
    0xe184,
    fontFamily: _line,
  ); // checkCircle
  static const IconData selected = IconData(
    0xe184,
    fontFamily: _solid,
  ); // checkCircle
  static const IconData radioOn = IconData(
    0xeb08,
    fontFamily: _solid,
  ); // radioButton
  static const IconData radioOff = IconData(
    0xe18a,
    fontFamily: _line,
  ); // circle

  // ── সিঙ্ক / অ্যাকাউন্ট ─────────────────────────────────────
  static const IconData sync = IconData(
    0xe094,
    fontFamily: _line,
  ); // arrowsClockwise
  static const IconData cloud = IconData(0xe1aa, fontFamily: _line); // cloud
  static const IconData syncing = IconData(
    0xe1ae,
    fontFamily: _line,
  ); // cloudArrowUp
  static const IconData syncPending = IconData(
    0xe1ae,
    fontFamily: _line,
  ); // cloudArrowUp
  static const IconData synced = IconData(
    0xe1b0,
    fontFamily: _line,
  ); // cloudCheck
  static const IconData syncOff = IconData(
    0xe1b6,
    fontFamily: _line,
  ); // cloudSlash
  static const IconData login = IconData(0xe428, fontFamily: _line); // signIn
  static const IconData logout = IconData(0xe42a, fontFamily: _line); // signOut
  static const IconData lock = IconData(0xe2fa, fontFamily: _line); // lock
  static const IconData pin = IconData(0xe752, fontFamily: _line); // password
  static const IconData show = IconData(0xe220, fontFamily: _line); // eye
  static const IconData hide = IconData(0xe224, fontFamily: _line); // eyeSlash
  static const IconData appLock = IconData(
    0xe23e,
    fontFamily: _line,
  ); // fingerprint

  // ── ডাটা / অ্যাপ ───────────────────────────────────────────
  static const IconData export = IconData(0xeaf0, fontFamily: _line); // export
  static const IconData wipe = IconData(0xe21e, fontFamily: _line); // eraser
  static const IconData deleteAccount = IconData(
    0xe4ce,
    fontFamily: _line,
  ); // userMinus
  static const IconData update = IconData(
    0xe030,
    fontFamily: _line,
  ); // arrowCircleUp
  static const IconData download = IconData(
    0xe20c,
    fontFamily: _line,
  ); // downloadSimple

  // ── ছবি / অডিও ─────────────────────────────────────────────
  static const IconData camera = IconData(0xe10e, fontFamily: _line); // camera
  static const IconData gallery = IconData(0xe836, fontFamily: _line); // images
  static const IconData play = IconData(0xe3d0, fontFamily: _solid); // play
  static const IconData pause = IconData(0xe39e, fontFamily: _solid); // pause
  static const IconData stop = IconData(0xe46c, fontFamily: _solid); // stop
  static const IconData previous = IconData(
    0xe5a4,
    fontFamily: _solid,
  ); // skipBack
  static const IconData next = IconData(
    0xe5a6,
    fontFamily: _solid,
  ); // skipForward

  /// থিম (হালকা/গাঢ়)।
  static const IconData theme = IconData(
    0xe18c,
    fontFamily: _line,
  ); // circleHalf

  /// লেখার আকার (Aa)।
  static const IconData textSize = IconData(
    0xe6ee,
    fontFamily: _line,
  ); // textAa

  // ── নিচের বার (সাধারণ / বাছাই করা) ──────────────────────────
  static const IconData navHome = IconData(0xe2c2, fontFamily: _line); // house
  static const IconData navHomeSelected = IconData(
    0xe2c2,
    fontFamily: _solid,
  ); // house
  static const IconData navCashbook = IconData(
    0xe78e,
    fontFamily: _line,
  ); // coins
  static const IconData navCashbookSelected = IconData(
    0xe78e,
    fontFamily: _solid,
  ); // coins
  static const IconData navLedger = IconData(
    0xe68a,
    fontFamily: _line,
  ); // wallet
  static const IconData navLedgerSelected = IconData(
    0xe68a,
    fontFamily: _solid,
  ); // wallet
  static const IconData navReports = IconData(
    0xe15a,
    fontFamily: _line,
  ); // chartPieSlice
  static const IconData navReportsSelected = IconData(
    0xe15a,
    fontFamily: _solid,
  ); // chartPieSlice
  static const IconData navProfile = IconData(
    0xe4c4,
    fontFamily: _line,
  ); // userCircle
  static const IconData navProfileSelected = IconData(
    0xe4c4,
    fontFamily: _solid,
  ); // userCircle
}

/// Phosphor Icons-এর ফন্ট (MIT, assets/fonts/phosphor) — pubspec.yaml-এ
/// এই নামে নিবন্ধিত। phosphor_flutter প্যাকেজ নতুন Flutter-এ চলে না
/// (IconData এখন final ক্লাস), তাই ফন্ট সরাসরি রাখা হয়েছে আর কোডপয়েন্ট
/// এখানে। নতুন আইকনের কোডপয়েন্ট: https://phosphoricons.com থেকে নাম নিয়ে
/// github.com/phosphor-icons/flutter-এর phosphor_icons_regular.dart দেখুন।
const _line = 'PhosphorRegular';
const _solid = 'PhosphorFill';
