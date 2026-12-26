import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// থিম — ফোন অনুযায়ী (ডিফল্ট), হালকা বা গাঢ়। লেখার আকারের মতোই প্রতিটা
/// ফোনের নিজের পছন্দ।
enum ThemeChoice {
  light('হালকা', ThemeMode.light),
  dark('গাঢ়', ThemeMode.dark);

  const ThemeChoice(this.label, this.mode);
  final String label;
  final ThemeMode mode;
}

/// লেখার আকার — অ্যাপের ভেতর থেকে বাছাই। প্রতিটা ফোনের নিজের পছন্দ (সিঙ্ক
/// হয় না), কারণ একই অ্যাকাউন্ট কেউ বড়, কেউ ছোট লেখায় চালাতে পারেন।
enum TextSize {
  small('ছোট', 0.9),
  normal('স্বাভাবিক', 1.0),
  large('বড়', 1.15),
  xlarge('খুব বড়', 1.3);

  const TextSize(this.label, this.factor);
  final String label;
  final double factor;
}

/// দেখার পছন্দ (লেখার আকার + থিম)। বাছাই না থাকলে (ডিফল্ট) ফোনের
/// সেটিংসের লেখার আকারই — প্রায় ২০-২৫%
/// মানুষ ফোনেই লেখা বড় করে রাখেন, তাঁদের আলাদা কিছু করতে হয় না।
class TextSizeService extends ChangeNotifier {
  TextSizeService._();
  static final TextSizeService instance = TextSizeService._();

  static const _key = 'text_size';

  /// ফোনের সেটিং খুব বড় হলেও লেআউট যেন না ভাঙে।
  static const _maxSystem = 1.6;

  SharedPreferences? _prefs;

  Future<void> init() async => _prefs = await SharedPreferences.getInstance();

  /// null = ফোনের সেটিং অনুযায়ী।
  TextSize? get choice {
    final name = _prefs?.getString(_key);
    return TextSize.values.where((t) => t.name == name).firstOrNull;
  }

  Future<void> set(TextSize? t) async {
    if (t == null) {
      await _prefs?.remove(_key);
    } else {
      await _prefs?.setString(_key, t.name);
    }
    notifyListeners();
  }

  static const _themeKey = 'theme_choice';

  /// null = ফোনের সেটিং অনুযায়ী (আলো/অন্ধকার নিজে থেকে)।
  ThemeChoice? get theme {
    final name = _prefs?.getString(_themeKey);
    return ThemeChoice.values.where((t) => t.name == name).firstOrNull;
  }

  ThemeMode get themeMode => theme?.mode ?? ThemeMode.system;

  Future<void> setTheme(ThemeChoice? t) async {
    if (t == null) {
      await _prefs?.remove(_themeKey);
    } else {
      await _prefs?.setString(_themeKey, t.name);
    }
    notifyListeners();
  }

  /// ফোনের [system] আকার থেকে অ্যাপে কোনটা লাগবে।
  TextScaler scaler(TextScaler system) {
    final c = choice;
    return c == null
        ? system.clamp(maxScaleFactor: _maxSystem)
        : TextScaler.linear(c.factor);
  }
}
