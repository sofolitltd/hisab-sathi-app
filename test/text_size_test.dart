import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hisab_sathi/core/text_size.dart';

void main() {
  final s = TextSizeService.instance;
  double at(double system) =>
      s.scaler(TextScaler.linear(system)).scale(10) / 10;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await s.init();
  });

  test('ডিফল্টে ফোনের সেটিং মানে', () {
    expect(s.choice, isNull);
    expect(at(1.2), closeTo(1.2, 1e-9));
  });

  test('ফোনে খুব বড় হলেও লেআউট বাঁচাতে ১.৬-এ থামে', () {
    expect(at(2.0), closeTo(1.6, 1e-9));
  });

  test('অ্যাপে বাছলে ফোনের সেটিং উপেক্ষা, ফেরালে আবার ফোনের', () async {
    await s.set(TextSize.large);
    expect(at(2.0), closeTo(1.15, 1e-9));
    await s.set(TextSize.small);
    expect(at(1.0), closeTo(0.9, 1e-9));
    await s.set(null);
    expect(at(1.3), closeTo(1.3, 1e-9));
  });

  test('থিম: ডিফল্টে ফোন অনুযায়ী, বাছলে সেটাই', () async {
    expect(s.themeMode, ThemeMode.system);
    await s.setTheme(ThemeChoice.dark);
    expect(s.themeMode, ThemeMode.dark);
    await s.setTheme(null);
    expect(s.themeMode, ThemeMode.system);
  });
}
