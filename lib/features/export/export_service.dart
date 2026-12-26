import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';

/// সব হিসাব CSV ফাইলে (Excel / Google Sheets-এ খোলে) বানিয়ে শেয়ার করা —
/// যেমন অ্যাকাউন্ট মোছার আগে নিজের কাছে একটা কপি রাখতে।
abstract final class ExportService {
  /// ফাইলগুলো বানিয়ে শেয়ার শিট খোলে। কোনো হিসাব না থাকলে false।
  static Future<bool> shareAll() async {
    final files = await _build();
    if (files.isEmpty) return false;
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final xfiles = <XFile>[];
    final names = <String>[];
    final dir = kIsWeb ? null : await getTemporaryDirectory();
    for (final MapEntry(key: base, value: bytes) in files.entries) {
      final name = 'hisab-sathi-$base-$stamp.csv';
      names.add(name);
      if (dir == null) {
        // ব্রাউজারে ফাইল লেখার জায়গা নেই — সরাসরি শেয়ার/ডাউনলোডে যায়।
        xfiles.add(XFile.fromData(bytes, name: name, mimeType: 'text/csv'));
      } else {
        final f = File(p.join(dir.path, name));
        await f.writeAsBytes(bytes);
        xfiles.add(XFile(f.path, mimeType: 'text/csv'));
      }
    }
    await SharePlus.instance.share(
      ShareParams(
        files: xfiles,
        fileNameOverrides: names,
        text: 'হিসাব সাথী — সব হিসাবের কপি ($stamp)',
      ),
    );
    return true;
  }

  /// ফাইলের নাম (ইংরেজি, যাতে সব অ্যাপে খোলে) → CSV-র বাইট। খালি টেবিল বাদ।
  static Future<Map<String, Uint8List>> _build() async {
    final store = Store.instance;
    final rows = await store.exportRows();
    final out = <String, Uint8List>{};
    void add(String name, List<String> header, List<List<Object?>> body) {
      if (body.isNotEmpty) out[name] = _csv([header, ...body]);
    }

    add(
      'people',
      ['নাম', 'ফোন', 'ঠিকানা', 'অবস্থা', 'টাকা'],
      [
        for (final c in store.all)
          [
            c.name,
            [c.phone, ...c.extraPhones].where((s) => s.isNotEmpty).join(' / '),
            c.address,
            !c.hasDue
                ? 'মিটে গেছে'
                : c.balance > 0
                ? 'পাবো'
                : 'দেবো',
            _num(c.balance.abs()),
          ],
      ],
    );
    add(
      'transactions',
      ['তারিখ', 'ব্যক্তি', 'ফোন', 'ধরন', 'টাকা', 'নোট'],
      [
        for (final r in rows['entries']!)
          [
            _date(r['date']),
            r['customer_name'],
            r['customer_phone'],
            entryWord(r['type'] == 'baki' ? EntryType.baki : EntryType.joma),
            _num(r['amount']),
            r['note'],
          ],
      ],
    );
    add(
      'income-expense',
      ['তারিখ', 'ধরন', 'ক্যাটেগরি', 'টাকা', 'নোট'],
      [
        for (final r in rows['expenses']!)
          [
            _date(r['date']),
            r['kind'] == 'income' ? 'আয়' : 'ব্যয়',
            r['category'],
            _num(r['amount']),
            r['note'],
          ],
      ],
    );
    add(
      'sales',
      [
        'তারিখ',
        'পণ্য',
        'পরিমাণ',
        'একক দাম',
        'পেয়েছি',
        'ছাড়',
        'লাভ',
        'ক্রেতা',
        'নোট',
      ],
      [
        for (final r in rows['sales']!)
          [
            _date(r['date']),
            r['product_name'],
            _num(r['quantity']),
            _num(r['unit_sell_price']),
            _num(r['received_amount']),
            _num(r['discount']),
            _num(r['profit']),
            r['customer_name'],
            r['note'],
          ],
      ],
    );
    add(
      'purchases',
      ['তারিখ', 'পণ্য', 'পরিমাণ', 'একক দাম', 'মোট', 'নোট'],
      [
        for (final r in rows['purchases']!)
          [
            _date(r['date']),
            r['product_name'],
            _num(r['quantity']),
            _num(r['unit_cost']),
            _num(
              ((r['quantity'] as num?) ?? 0) * ((r['unit_cost'] as num?) ?? 0),
            ),
            r['note'],
          ],
      ],
    );
    add(
      'products',
      ['নাম', 'কেনা দাম', 'বিক্রয় দাম', 'একক'],
      [
        for (final r in rows['products']!)
          [
            r['name'],
            _num(r['buy_price']),
            _num(r['sell_price']),
            r['unit'] == 'amount' ? 'টাকা' : 'পিস',
          ],
      ],
    );
    return out;
  }

  static final _fmt = DateFormat('yyyy-MM-dd hh:mm a');

  static String _date(Object? ms) =>
      ms is int ? _fmt.format(DateTime.fromMillisecondsSinceEpoch(ms)) : '';

  /// Excel যেন সংখ্যা হিসেবে পড়ে — ইংরেজি ডিজিট, অপ্রয়োজনীয় দশমিক ছাড়া।
  static String _num(Object? v) {
    if (v is! num) return '';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  }

  /// UTF-8 BOM সহ CSV — না দিলে Excel বাংলা লেখা ভেঙে দেখায়।
  static Uint8List _csv(List<List<Object?>> table) {
    String cell(Object? v) {
      final s = (v ?? '').toString();
      return RegExp(r'[",\n\r]').hasMatch(s)
          ? '"${s.replaceAll('"', '""')}"'
          : s;
    }

    final text = table.map((r) => r.map(cell).join(',')).join('\r\n');
    return Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]);
  }
}
