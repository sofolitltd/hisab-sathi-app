import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

/// ডিজাইন টোকেন — Material 3 Expressive-এর মাপ। কোনো স্ক্রিনে হাতে লেখা
/// সংখ্যা (যেমন `fontSize: 13`, `BorderRadius.circular(14)`) না দিয়ে এখান
/// থেকে নিন, তাহলে অ্যাপ জুড়ে মাপ এক থাকে। `test/design_system_test.dart`
/// লেখার আকার ও কোণার বাঁকের হাতে লেখা সংখ্যা ধরে ফেলে।

/// ফাঁকা জায়গা — ৪-এর গুণিতক।
abstract final class Space {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double x2l = 24;
  static const double x3l = 32;
  static const double x4l = 40;
  static const double x5l = 48;

  /// স্ক্রিনের দুই পাশের ফাঁকা।
  static const double page = lg;

  /// নিচের ভাসমান বাটনের নিচে লিস্টের শেষে রাখা ফাঁকা।
  static const double fabClearance = 104;
}

/// কোণার বাঁক — M3 Expressive shape scale।
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double x2l = 28;
  static const double full = 999;

  static BorderRadius all(double r) => BorderRadius.circular(r);
}

/// লেখার আকার — বাংলা লেখা পড়ার মতো ধাপে সাজানো। নতুন কোডে সম্ভব হলে
/// `Theme.of(context).textTheme` ব্যবহার করুন; শুধু আকার বদলাতে এগুলো।
abstract final class FontSize {
  /// ছোট লেবেল, ব্যাজ।
  static const double caption = 12;

  /// সহায়ক লেখা, সাবটাইটেল।
  static const double small = 14;

  /// সাধারণ লেখা।
  static const double body = 16;

  /// একটু বড় লেখা, কার্ডের শিরোনাম।
  static const double bodyLarge = 18;

  /// পাতার শিরোনাম, টাকার অঙ্ক।
  static const double title = 20;

  /// বড় সংখ্যা।
  static const double headline = 24;

  /// মূল ব্যালান্স।
  static const double display = 28;
  static const double hero = 32;
}

/// নড়াচড়া — M3 Expressive-এর স্প্রিং-এর কাছাকাছি সময় ও কার্ভ।
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 450);

  /// সাধারণ জায়গা বদল — শেষে একটু নরম হয়ে থামে।
  static const Curve standard = Curves.easeOutCubic;

  /// বড় পরিবর্তন (পাতা, শিট) — Expressive "emphasized" ধাঁচের।
  static const Curve emphasized = Curves.easeInOutCubicEmphasized;

  /// একটু লাফিয়ে থামা — বাটন, চিপ, আইকনের ছোট প্রতিক্রিয়ায়।
  static const Curve spring = Curves.easeOutBack;
}
