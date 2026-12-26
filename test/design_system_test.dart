import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// ডিজাইন সিস্টেমের পাহারাদার — অ্যাপ জুড়ে আইকন, লেখার আকার, ফাঁকা জায়গা
/// আর কোণার বাঁক যেন একই থাকে। কেউ স্ক্রিনে সরাসরি `Icons.add` বা `fontSize: 13` লিখলে
/// এই টেস্ট ফেল করে আর কোন ফাইলের কোন লাইন, তা দেখায়।
///
/// ঠিক করতে: আইকন `AppIcons` থেকে (lib/core/design/app_icons.dart), মাপ
/// `FontSize` / `AppRadius` / `Space` থেকে (lib/core/design/tokens.dart)।
/// ছবির বা আইকনের নিজের মাপ (যেমন `SizedBox(width: 52, height: 52)`) এর
/// আওতায় নয় — শুধু ফাঁকা রাখার মাপ।
void main() {
  // ডিজাইন সিস্টেম নিজে, আর পিক্সেল-মাপে আঁকা প্রিন্ট স্লিপ ও স্টেটমেন্টের ছবি
  // (সেখানে মাপ কাগজের হিসাবে, স্ক্রিনের নয়) বাদ।
  const allowed = ['lib/core/design/', 'lib/core/theme/'];
  const fixedPixel = ['lib/features/printing/', 'lib/features/statement/'];

  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .map((f) => f.path.replaceAll(r'\', '/'))
      .where((p) => !allowed.any(p.startsWith))
      .toList();

  List<String> find(RegExp pattern, {bool skipFixedPixel = false}) => [
    for (final path in files)
      if (!(skipFixedPixel && fixedPixel.any(path.startsWith)))
        for (final (i, line) in File(path).readAsLinesSync().indexed)
          if (pattern.hasMatch(line) && !line.trimLeft().startsWith('//'))
            '$path:${i + 1}: ${line.trim()}',
  ];

  test('আইকন শুধু AppIcons থেকে', () {
    expect(
      find(RegExp(r'(^|[^A-Za-z])(Icons|PhosphorIcons\w*)\.')),
      isEmpty,
      reason: 'Icons.… / PhosphorIcons… না, AppIcons.… ব্যবহার করুন',
    );
  });

  test('লেখার আকার FontSize থেকে', () {
    expect(
      find(RegExp(r'fontSize:\s*\d'), skipFixedPixel: true),
      isEmpty,
      reason: 'fontSize: 13 না, fontSize: FontSize.small ইত্যাদি',
    );
  });

  test('ফাঁকা জায়গা Space থেকে', () {
    // শূন্য ছাড়া যেকোনো সংখ্যা — EdgeInsets-এর ভেতরে (একাধিক লাইনেও),
    // ফাঁকা রাখার SizedBox-এ আর Row/Wrap/Grid-এর spacing-এ।
    final number = RegExp(
      r'(?<![\w.])(?!0(?:\.0)?(?![\w.]))\d+(?:\.\d+)?(?![\w.])',
    );
    final spacer = RegExp(
      r'SizedBox\(\s*(?:height|width):\s*\d+(?:\.\d+)?\s*,?\s*\)|'
      r'\b(?:mainAxisSpacing|crossAxisSpacing|runSpacing|spacing):\s*\d',
    );
    final found = <String>[];
    for (final path in files) {
      if (fixedPixel.any(path.startsWith)) continue;
      final src = File(path).readAsStringSync();
      String at(int offset) =>
          '$path:${'\n'.allMatches(src.substring(0, offset)).length + 1}';
      for (final m in RegExp(
        r'EdgeInsets(?:Directional)?\.\w+\(',
      ).allMatches(src)) {
        final open = m.end - 1;
        var depth = 0, close = open;
        for (; close < src.length; close++) {
          if (src[close] == '(') depth++;
          if (src[close] == ')' && --depth == 0) break;
        }
        final args = src.substring(open + 1, close);
        if (number.hasMatch(args)) {
          found.add('${at(m.start)}: EdgeInsets($args)');
        }
      }
      for (final m in spacer.allMatches(src)) {
        found.add('${at(m.start)}: ${m.group(0)}');
      }
    }
    expect(
      found,
      isEmpty,
      reason:
          'EdgeInsets.all(16) / SizedBox(height: 8) না, Space.lg / Space.sm',
    );
  });

  test('ডায়ালগের বাটন DialogButtons দিয়ে (বড়, ওপর-নিচে)', () {
    final found = <String>[];
    for (final path in files) {
      final src = File(path).readAsStringSync();
      for (final m in RegExp(r'AlertDialog\(').allMatches(src)) {
        // এই ডায়ালগের actions-এর শুরু থেকে কিছুটা দেখে নেওয়া যথেষ্ট।
        final a = src.indexOf('actions:', m.end);
        if (a < 0) continue;
        final head = src.substring(a, (a + 80).clamp(0, src.length));
        if (!head.contains('DialogButtons')) {
          final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
          found.add('$path:$line');
        }
      }
    }
    expect(
      found,
      isEmpty,
      reason: 'actions: [DialogButtons(children: [আসল কাজ, বাতিল])] লিখুন',
    );
  });

  test('ঘরের সামনে শুধু আইকন, prefixText নয়', () {
    // prefixText খালি ঘরেও hint-কে ডানে সরিয়ে দেয়, তাই পাশের ঘরের সাথে
    // লেখা এক সারিতে থাকে না।
    expect(
      find(RegExp(r'prefixText:')),
      isEmpty,
      reason: 'prefixText বাদ দিন, prefixIcon: Icon(AppIcons.…) ব্যবহার করুন',
    );
  });

  test('কোণার বাঁক AppRadius থেকে', () {
    expect(
      find(RegExp(r'Radius\.circular\(\s*\d'), skipFixedPixel: true),
      isEmpty,
      reason: 'BorderRadius.circular(14) না, AppRadius.lg ইত্যাদি',
    );
  });
}
