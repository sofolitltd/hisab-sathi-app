import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show DateUtils;
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/notifications/notifier.dart';
import 'package:hisab_sathi/core/photo/photo.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/core/utils/utils.dart';

part 'schema.dart';
part 'store_cash.dart';
part 'store_customers.dart';
part 'store_data.dart';
part 'store_entries.dart';
part 'store_expenses.dart';
part 'store_guest.dart';
part 'store_logs.dart';
part 'store_products.dart';
part 'store_purchases.dart';
part 'store_sales.dart';
part 'store_schedule.dart';
part 'store_stats.dart';
part 'store_sync.dart';

/// অ্যাপের সব ডাটা (লোকাল SQLite) — একটাই জায়গা থেকে পড়া/লেখা হয়।
///
/// অফলাইন-ফার্স্ট: সব কাজ আগে লোকাল ডাটাবেসে হয়। পরে অনলাইন সিঙ্ক যোগ করার
/// জন্য প্রতিটা রেকর্ডে আছে —
///   uid        : সব ডিভাইসে একই থাকা স্থায়ী আইডি (লোকাল `id` শুধু এই ফোনের)
///   updated_at : শেষ পরিবর্তনের সময় (সিঙ্কে কোনটা নতুন তা বোঝার জন্য)
///   deleted    : মুছলে সাথে সাথে না মুছে চিহ্ন দেওয়া, যাতে সার্ভারেও মোছা যায়
///   dirty      : ১ = সার্ভারে এখনো পাঠানো হয়নি
class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  late Database _db;

  /// সবার তালিকা — কোনো মোড দিয়ে ফিল্টার হয় না, যার যার direction তার
  /// balance-এর sign থেকে লাইভ গণনা হয়।
  List<Customer> all = [];
  bool loaded = false;

  /// ক্রয়-বিক্রয়ের প্রোডাক্ট লিস্ট — মেমোরিতে ক্যাশ করা, [refreshProducts] এ রিলোড হয়।
  List<Product> products = [];

  /// আগের নাম ধরে রাখা হলো কম জায়গায় বদলাতে হয় — আসলে সবাই।
  List<Customer> get customers => all;

  /// [l] খাতার মোট — balance ঋণাত্মক হতে পারে (payable দিক), তাই abs() ব্যবহার।
  double totalOf(Ledger l) => all.fold(
    0,
    (s, c) => c.direction == l && c.hasDue ? s + c.balance.abs() : s,
  );

  static final _rand = Random.secure();
  static String newUid() => List.generate(
    16,
    (_) => _rand.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();

  /// লোকাল ডাটা বদলালে সিঙ্ক সার্ভিসকে জানানোর হুক।
  VoidCallback? onLocalChange;

  /// ইতিহাস বদলালে বাড়ে — খোলা পাতাগুলো আবার পড়ে নেয়।
  final logsChanged = ValueNotifier(0);

  // প্রতিটা অ্যাকাউন্টের আলাদা ডাটাবেস ফাইল — নইলে এক ফোনে অন্য অ্যাকাউন্টে
  // লগইন করলে আগের জনের খাতা দেখাত (আর সিঙ্কে তার সার্ভারেও চলে যেত)।
  // পুরোনো `hisab_sathi.db` ফাইলটা যার, তার নাম্বার এখানে থাকে; বাকিদের
  // `hisab_sathi_<phone>.db`, আর লগআউট অবস্থায় `hisab_sathi_guest.db`।
  static const _kLegacyOwner = 'db_legacy_owner';
  static const _kGuestDeclined = 'db_guest_declined';
  static const _kLayout = 'db_per_account';
  static const _legacyFile = 'hisab_sathi.db';

  late SharedPreferences _prefs;
  String? _openFile;

  /// লগআউট অবস্থায় লেখা কয়টা হিসাব এই অ্যাকাউন্টে আনার অপেক্ষায় — ০-এর বেশি
  /// হলে [Shell] জিজ্ঞেস করে আনবে কি না।
  final guestRecords = ValueNotifier(0);

  /// যে অ্যাকাউন্টের ডাটাবেস এখন খোলা (null = লগআউট/অতিথি)।
  String? owner;

  /// [phone] = এখন লগইন করা অ্যাকাউন্ট (না থাকলে null)। [previousPhone] —
  /// আপডেটের আগে এই ফোনে যে নাম্বার ব্যবহার হয়েছিল, পুরোনো ফাইল তারই।
  Future<void> init({String? phone, String? previousPhone}) async {
    if (kIsWeb) databaseFactory = databaseFactoryFfiWeb;
    _prefs = await SharedPreferences.getInstance();
    if (!(_prefs.getBool(_kLayout) ?? false)) {
      final prev = phone ?? previousPhone;
      if (prev != null) await _prefs.setString(_kLegacyOwner, prev);
      await _prefs.setBool(_kLayout, true);
    }
    await _openFor(phone);
    await _countGuestRecords();
  }

  static const _guestFile = 'hisab_sathi_guest.db';

  String _fileFor(String? phone) {
    final legacyOwner = _prefs.getString(_kLegacyOwner);
    if (phone == null) return legacyOwner == null ? _legacyFile : _guestFile;
    // কেউ দাবি না করা পুরোনো ফাইল (লগইন ছাড়া লেখা খাতা) প্রথম লগইনকারীর।
    if (legacyOwner == null || legacyOwner == phone) return _legacyFile;
    return 'hisab_sathi_$phone.db';
  }

  Future<void> _lock = Future.value();

  /// একটার পর একটা চালায় — অ্যাকাউন্ট বদল আর সিঙ্কের লেখা যেন একসাথে না হয়।
  Future<T> _exclusive<T>(Future<T> Function() body) {
    final result = _lock.then((_) => body());
    _lock = result.then((_) {}, onError: (_) {});
    return result;
  }

  /// প্রতিবার অ্যাকাউন্ট (ডাটাবেস) বদলালে বাড়ে।
  int get session => _session;
  int _session = 0;

  /// [session]-এর অ্যাকাউন্ট এখনো খোলা থাকলেই [body] চালায়, আর শেষ না হওয়া
  /// পর্যন্ত অ্যাকাউন্ট বদলাতে দেয় না। বদলে গিয়ে থাকলে [AccountSwitched] —
  /// নইলে এক অ্যাকাউন্টের চলমান সিঙ্ক অন্যের খাতায় লিখে ফেলত।
  Future<T> forSession<T>(int session, Future<T> Function() body) =>
      _exclusive(() {
        if (session != _session) throw AccountSwitched();
        return body();
      });

  /// লগইন/লগআউটে ওই অ্যাকাউন্টের ডাটাবেসে বদলায়। একই হলে কিছু করে না।
  Future<void> switchTo(String? phone) => _exclusive(() async {
    if (phone == null) await _prefs.remove(_kGuestDeclined);
    if (_fileFor(phone) == _openFile) {
      if (owner != phone) _session++;
      await _claim(phone);
      owner = phone;
      UserTypeService.instance.switchTo(phone);
      return;
    }
    // আগের অ্যাকাউন্টের কাস্টমার রিমাইন্ডার যেন নতুনজনের ফোনে না আসে।
    for (final c in all) {
      await Notifier.cancel(c.id);
    }
    final old = _db;
    await _openFor(phone);
    UserTypeService.instance.switchTo(phone);
    await old.close();
    await rescheduleAll();
    logsChanged.value++;
    await _countGuestRecords();
  });

  Future<void> _claim(String? phone) async {
    if (phone != null && _prefs.getString(_kLegacyOwner) == null) {
      await _prefs.setString(_kLegacyOwner, phone);
    }
  }

  Future<String> _path(String file) async =>
      kIsWeb ? file : p.join(await getDatabasesPath(), file);

  Future<void> _openFor(String? phone) async {
    final file = _fileFor(phone);
    final db = await _openFileDb(file);
    await _claim(phone);
    _db = db;
    _openFile = file;
    owner = phone;
    _session++;
    await refresh();
    await refreshProducts();
  }

  Future<Database> _openFileDb(String file) async => openDatabase(
    await _path(file),
    version: 16,
    onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
    onUpgrade: (db, oldVersion, _) async {
      if (oldVersion < 2) {
        await db.execute(
          "ALTER TABLE customers ADD COLUMN photo TEXT NOT NULL DEFAULT ''",
        );
      }
      if (oldVersion < 3) await _addSyncColumns(db);
      if (oldVersion < 4) {
        await db.execute(
          "ALTER TABLE customers ADD COLUMN ledger TEXT NOT NULL DEFAULT 'pabo'",
        );
      }
      if (oldVersion < 5) {
        await db.execute(
          "ALTER TABLE customers ADD COLUMN extra_phones TEXT NOT NULL DEFAULT ''",
        );
      }
      if (oldVersion < 6) await _createContactLogs(db);
      if (oldVersion < 7) {
        await db.execute(
          "ALTER TABLE customers ADD COLUMN plan TEXT NOT NULL DEFAULT ''",
        );
      }
      if (oldVersion < 8) await _unifyBalanceDirection(db);
      if (oldVersion < 9) await _createPurchaseSaleTables(db);
      if (oldVersion < 10) await _allowSaleWithoutProduct(db);
      if (oldVersion < 11) await _addSalesProfitColumn(db);
      if (oldVersion < 12) await _addProductsUnitColumn(db);
      if (oldVersion < 13) await _addSalesDiscountColumn(db);
      if (oldVersion < 14) await _createExpensesTable(db);
      if (oldVersion < 15) await _addExpensesKindColumn(db);
      if (oldVersion < 16) await _addPhotoPendingColumn(db);
    },
    onCreate: (db, _) async {
      await db.execute('''
          CREATE TABLE customers (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uid TEXT NOT NULL UNIQUE,
            ledger TEXT NOT NULL DEFAULT 'pabo',
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            extra_phones TEXT NOT NULL DEFAULT '',
            plan TEXT NOT NULL DEFAULT '',
            address TEXT NOT NULL DEFAULT '',
            photo TEXT NOT NULL DEFAULT '',
            due_date INTEGER,
            reminder_at INTEGER,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1
          )''');
      await db.execute('''
          CREATE TABLE entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            uid TEXT NOT NULL UNIQUE,
            customer_id INTEGER NOT NULL REFERENCES customers(id) ON DELETE CASCADE,
            customer_uid TEXT NOT NULL,
            type TEXT NOT NULL,
            amount REAL NOT NULL,
            date INTEGER NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            updated_at INTEGER NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            dirty INTEGER NOT NULL DEFAULT 1
          )''');
      await db.execute(
        'CREATE INDEX idx_entries_customer ON entries(customer_id)',
      );
      await _createContactLogs(db);
      await _createPurchaseSaleTables(db);
      await _addSalesDiscountColumn(db);
      await _createExpensesTable(db);
      await _addExpensesKindColumn(db);
      await _addPhotoPendingColumn(db);
    },
  );

  Future<void> refresh() async {
    final rows = await _db.rawQuery('''
      SELECT c.*,
        COALESCE(SUM(CASE WHEN e.type = 'baki' THEN e.amount ELSE -e.amount END), 0) AS balance,
        MAX(e.date) AS last_entry_at,
        MAX(CASE WHEN e.type = 'baki' THEN e.date END) AS last_baki_at,
        MAX(CASE WHEN e.type = 'joma' THEN e.date END) AS last_joma_at
      FROM customers c
      LEFT JOIN entries e ON e.customer_id = c.id AND e.deleted = 0
      WHERE c.deleted = 0
      GROUP BY c.id
    ''');
    all = (await _withPlanPaid(rows)).map(Customer.fromMap).toList();
    loaded = true;
    notifyListeners();
    scheduleDaily();
  }

  /// এক্সটেনশন থেকে `notifyListeners()` protected বলে সরাসরি ডাকা যায় না।
  void _notify() => notifyListeners();

  Customer? byId(int id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// কাজ শেষ হওয়ার আগেই অন্য অ্যাকাউন্টে বদলে গেছে ([Store.forSession])।
class AccountSwitched implements Exception {}

int _now() => DateTime.now().millisecondsSinceEpoch;

/// পরিবর্তিত রেকর্ডে সিঙ্ক-ফিল্ড বসানো।
Map<String, Object?> _touch(Map<String, Object?> values) => {
  ...values,
  'updated_at': _now(),
  'dirty': 1,
};
