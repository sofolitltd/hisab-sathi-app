import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/notifications/notifier.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/sync/sync_service.dart';

const a = '01700000001', b = '01700000002';
final store = Store.instance;
final sync = SyncService.instance;
late Directory dir;

Future<void> start({
  String? phone,
  Map<String, Object> prefs = const {},
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  await UserTypeService.instance.init(phone);
  await store.init(phone: phone);
}

Future<double> balance(int id) async {
  await store.refresh();
  return store.byId(id)!.balance;
}

/// v1.2.1-এর (v8) ডাটাবেস, একজন কাস্টমার আর এক বাকিসহ।
Future<void> createV8(String path) async {
  final db = await openDatabase(
    path,
    version: 8,
    onCreate: (db, _) async {
      const tail =
          'updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0, '
          'dirty INTEGER NOT NULL DEFAULT 1';
      await db.execute(
        "CREATE TABLE customers (id INTEGER PRIMARY KEY AUTOINCREMENT, "
        "uid TEXT NOT NULL UNIQUE, ledger TEXT NOT NULL DEFAULT 'pabo', "
        "name TEXT NOT NULL, phone TEXT NOT NULL DEFAULT '', "
        "extra_phones TEXT NOT NULL DEFAULT '', plan TEXT NOT NULL DEFAULT '', "
        "address TEXT NOT NULL DEFAULT '', photo TEXT NOT NULL DEFAULT '', "
        'due_date INTEGER, reminder_at INTEGER, created_at INTEGER NOT NULL, '
        '$tail)',
      );
      await db.execute(
        'CREATE TABLE entries (id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'uid TEXT NOT NULL UNIQUE, customer_id INTEGER NOT NULL REFERENCES '
        'customers(id) ON DELETE CASCADE, customer_uid TEXT NOT NULL, '
        'type TEXT NOT NULL, amount REAL NOT NULL, date INTEGER NOT NULL, '
        "note TEXT NOT NULL DEFAULT '', $tail)",
      );
      await db.execute(
        'CREATE TABLE contact_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'uid TEXT NOT NULL UNIQUE, customer_id INTEGER NOT NULL REFERENCES '
        'customers(id) ON DELETE CASCADE, customer_uid TEXT NOT NULL, '
        "kind TEXT NOT NULL, note TEXT NOT NULL DEFAULT '', "
        'at INTEGER NOT NULL, $tail)',
      );
    },
  );
  await db.insert('customers', {
    'uid': 'c1', 'name': 'রহিম', 'created_at': 1, 'updated_at': 1, //
  });
  await db.insert('entries', {
    'uid': 'e1', 'customer_id': 1, 'customer_uid': 'c1', 'type': 'baki', //
    'amount': 500, 'date': 1, 'updated_at': 1,
  });
  await db.close();
}

/// স্মৃতিতে রাখা ছোট সার্ভার: কে কী পাঠালো তা টোকেন ধরে মনে রাখে।
class FakeServer {
  final pushed = <String, List<Map<String, dynamic>>>{};
  final sizes = <int>[];
  final photos = <String, String>{};
  Map<String, dynamic> pull = {};
  Future<void> Function(String path)? before;

  late final client = MockClient((req) async {
    final path = req.url.path;
    final pull = this.pull; // উত্তর তৈরি হয়ে গেছে, শুধু পৌঁছাতে দেরি
    await before?.call(path);
    final body = req.body.isEmpty ? <String, dynamic>{} : jsonDecode(req.body);
    final user = (req.headers['Authorization'] ?? '').replaceAll('Bearer ', '');
    Object out = {'ok': true};
    if (path.startsWith('/auth/register') || path == '/auth/login') {
      out = {
        'token': body['phone'],
        'phone': body['phone'],
        'user_type': 'job',
      };
    } else if (path == '/sync/push') {
      sizes.add(req.bodyBytes.length);
      (pushed[user] ??= []).add(body as Map<String, dynamic>);
    } else if (path == '/sync/pull') {
      out = {'customers': [], 'entries': [], 'logs': [], 'cursor': 9, ...pull};
    } else if (path == '/sync/photos') {
      final uids = (body['uids'] as List).cast<String>().take(2).toList();
      out = {
        'done': uids,
        'photos': [
          for (final u in uids)
            if (photos[u] != null) {'uid': u, 'photo': photos[u]},
        ],
      };
    }
    return http.Response.bytes(utf8.encode(jsonEncode(out)), 200);
  });

  Future<T> run<T>(Future<T> Function() f) =>
      http.runWithClient(f, () => client);

  Iterable<String> names(String user) => (pushed[user] ?? [])
      .expand((b) => (b['customers'] as List?) ?? const [])
      .map((c) => c['name'] as String);
}

Future<void> idle() async {
  do {
    await Future<void>.delayed(const Duration(milliseconds: 30));
  } while (sync.syncing);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    HttpOverrides.global = null;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    Notifier.disabled = true;
    await initializeDateFormatting('bn');
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    final secure = <String, String?>{};
    m.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (c) async {
        final key = c.arguments['key'] as String?;
        if (c.method == 'write') secure[key!] = c.arguments['value'] as String?;
        if (c.method == 'delete') secure.remove(key);
        return c.method == 'read' ? secure[key] : null;
      },
    );
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('hisab_test');
    await databaseFactory.setDatabasesPath(dir.path);
    store.onLocalChange = null;
  });

  group('আপডেট', () {
    test('v1.2.1 (v8) থেকে সরাসরি আপডেটে ডাটা থাকে, সব ফিচার চলে', () async {
      await createV8(p.join(dir.path, 'hisab_sathi.db'));
      await start();
      expect(store.all.single.balance, 500);
      final id = await store.addProduct(
        name: 'চাল',
        buyPrice: 40,
        sellPrice: 50,
      );
      await store.addSale(
        product: store.productById(id),
        productName: 'চাল',
        quantity: 2,
        receivedAmount: 100,
      );
      final t = await store.profitBetween(DateTime(2000), DateTime(2100));
      expect((t.sales, t.profit), (100, 20));
      await store.addExpense(income: true, category: 'বেতন', amount: 9);
      expect(await store.expenseTotalAll(income: true), 9);
    });

    test('আসল পুরোনো v9 (product_id NOT NULL) থেকেও বিক্রয় থাকে', () async {
      final path = p.join(dir.path, 'hisab_sathi.db');
      await createV8(path);
      final db = await openDatabase(path);
      const tail =
          'updated_at INTEGER NOT NULL, deleted INTEGER NOT NULL DEFAULT 0, '
          'dirty INTEGER NOT NULL DEFAULT 1';
      await db.execute(
        'CREATE TABLE products (id INTEGER PRIMARY KEY, uid TEXT UNIQUE, '
        'name TEXT, buy_price REAL, sell_price REAL, $tail)',
      );
      await db.execute(
        'CREATE TABLE sales (id INTEGER PRIMARY KEY, uid TEXT UNIQUE, '
        'product_id INTEGER NOT NULL, product_uid TEXT, product_name TEXT, '
        'unit_buy_price REAL, unit_sell_price REAL, quantity REAL, '
        'customer_id INTEGER, customer_uid TEXT, received_amount REAL, '
        'date INTEGER, note TEXT, $tail)',
      );
      await db.execute(
        'CREATE TABLE purchases (id INTEGER PRIMARY KEY, uid TEXT, '
        'product_id INTEGER, product_uid TEXT, quantity REAL, unit_cost REAL, '
        'date INTEGER, note TEXT, $tail)',
      );
      await db.insert('products', {
        'id': 1,
        'uid': 'p',
        'name': 'x',
        'updated_at': 1,
      });
      await db.insert('sales', {
        'uid': 's', 'product_id': 1, 'product_uid': 'p', 'product_name': 'x', //
        'unit_buy_price': 1, 'unit_sell_price': 7, 'quantity': 1,
        'customer_uid': '', 'received_amount': 7, 'date': 5, 'note': '',
        'updated_at': 1,
      });
      await db.setVersion(9);
      await db.close();
      await start();
      final s = await store.salesBetween(DateTime(1970), DateTime(2100));
      expect(s.single.unitSellPrice, 7);
    });
  });

  group('বিক্রয়ের বাকি', () {
    late Product rice;
    late int rahim, karim;
    Future<Sale> sale() async =>
        (await store.salesBetween(DateTime(2000), DateTime(2100))).single;
    Future<bool> edit(Sale s, {double? got, int? to, String note = ''}) =>
        store.updateSale(
          s,
          product: rice,
          productName: 'চাল',
          quantity: 1,
          receivedAmount: got ?? s.receivedAmount,
          customerId: to ?? s.customerId,
          date: s.date,
          note: note,
        );

    setUp(() async {
      await start(phone: a);
      final id = await store.addProduct(
        name: 'চাল',
        buyPrice: 60,
        sellPrice: 100,
      );
      rice = store.productById(id)!;
      rahim = await store.addCustomer(name: 'রহিম');
      karim = await store.addCustomer(name: 'করিম');
      await store.addSale(
        product: rice,
        productName: 'চাল',
        quantity: 1,
        receivedAmount: 30,
        customerId: rahim,
      );
      expect(await balance(rahim), 70);
    });

    test('টাকা বদলালে, শোধ হলে, আবার বাকি হলে খাতা মেলে', () async {
      expect(await edit(await sale(), got: 60), true);
      expect(await balance(rahim), 40);
      await edit(await sale(), got: 100);
      expect(await balance(rahim), 0);
      await edit(await sale(), got: 90);
      expect(await balance(rahim), 10);
    });

    test('কাস্টমার বদলালে বাকিও সরে, ফিরলে ফেরে', () async {
      await edit(await sale(), to: karim);
      expect((await balance(rahim), await balance(karim)), (0, 70));
      await edit(await sale(), to: rahim);
      expect((await balance(rahim), await balance(karim)), (70, 0));
    });

    test('মুছলে বাকিও মোছে, অন্য বাকি থাকে', () async {
      await store.addEntry(customerId: rahim, type: EntryType.baki, amount: 5);
      expect(await store.deleteSale(await sale()), true);
      expect(await balance(rahim), 5);
    });

    test('খাতায় হাতে করা সংশোধন শুধু নোট বদলালে নষ্ট হয় না', () async {
      final e = (await store.entriesOf(rahim)).single;
      await store.updateEntry(e, amount: 65, date: e.date);
      await edit(await sale(), note: 'নতুন');
      expect(await balance(rahim), 65);
    });

    test('আগের ভার্সনের বাকি মেলে; না মিললে জানায়, দুইবার বসায় না', () async {
      final db = await openDatabase(p.join(dir.path, 'hisab_sathi.db'));
      await db.update('entries', {'uid': 'random'});
      expect(await edit(await sale(), got: 50), true);
      expect(await balance(rahim), 50);
      await db.update('entries', {'uid': 'random', 'amount': 44});
      expect(await edit(await sale(), got: 20), false);
      expect(await balance(rahim), 44);
    });
  });

  group('আয়-ব্যয়ের বাকি', () {
    late int dokan, karim;
    Future<Expense> expense({bool income = false}) async => (await store
            .expensesBetween(DateTime(2000), DateTime(2100), income: income))
        .single;
    Future<void> edit(Expense e, {int? to, double due = 0}) =>
        store.updateExpense(
          e,
          category: e.category,
          amount: e.amount,
          date: e.date,
          customerId: to,
          due: due,
        );

    setUp(() async {
      await start(phone: a);
      dokan = await store.addCustomer(name: 'মুদি দোকান');
      karim = await store.addCustomer(name: 'করিম');
      // ১০০০ টাকার বাজার, ৩০০ দিলাম, ৭০০ বাকি — দোকানের কাছে দেনা।
      await store.addExpense(
        category: 'বাজার',
        amount: 1000,
        customerId: dokan,
        due: 700,
      );
    });

    test('ব্যয়ের বাকি দেনা হয়; ব্যয় তবুও পুরো ১০০০', () async {
      expect(await balance(dokan), -700);
      expect((await expense()).amount, 1000);
      final dues = await store.expenseDues();
      expect(dues[(await expense()).uid], (customerId: dokan, due: 700.0));
    });

    test('বাকি বদলালে, মানুষ বদলালে, পুরো শোধে খাতা মেলে', () async {
      await edit(await expense(), to: dokan, due: 400);
      expect(await balance(dokan), -400);
      await edit(await expense(), to: karim, due: 400);
      expect((await balance(dokan), await balance(karim)), (0, -400));
      await edit(await expense());
      expect((await balance(dokan), await balance(karim)), (0, 0));
      expect(await store.expenseDues(), isEmpty);
    });

    test('মুছলে বাকিও মোছে, হাতে লেখা অন্য এন্ট্রি থাকে', () async {
      await store.addEntry(customerId: dokan, type: EntryType.joma, amount: 50);
      await store.deleteExpense(await expense());
      expect(await balance(dokan), -50);
    });

    test('"আজ পেলাম"-এ বাকির এন্ট্রি নেই (হাতে কিছু আসেনি)', () async {
      expect((await store.totalsBetween(null, null)).joma, 700);
      expect((await store.totalsBetween(null, null, null, true)).joma, 0);
    });

    test('আয়ের বাকি পাওনা হয়', () async {
      await store.addExpense(
        income: true,
        category: 'টিউশনি',
        amount: 3000,
        customerId: karim,
        due: 3000,
      );
      expect(await balance(karim), 3000);
    });

    test('নগদ: বাকি রাখা অংশ আর বাকির এন্ট্রি গোনা হয় না', () async {
      // খাতায় হাতে: রহিম ৫০০ ফেরত দিল (এলো), করিমকে ২০০ ধার (গেলো)।
      await store.addEntry(customerId: karim, type: EntryType.joma, amount: 500);
      await store.addEntry(customerId: karim, type: EntryType.baki, amount: 200);
      // বাকিতে বিক্রি: ১০০ টাকার, ৩০ পেলাম, ৭০ পাওনা (খাতায় দিলাম ৭০)।
      final rice = store.productById(
        await store.addProduct(name: 'চাল', buyPrice: 60, sellPrice: 100),
      )!;
      await store.addSale(
        product: rice,
        productName: 'চাল',
        quantity: 1,
        receivedAmount: 30,
        customerId: karim,
      );
      // সত্যিই বাকির এন্ট্রি হয়েছে: বিক্রয়ের বাকি ৭০ + ধার ২০০ − ফেরত ৫০০।
      expect(await balance(karim), 70 + 200 - 500);
      final cash = await store.cashBetween(DateTime(2000), DateTime(2100));
      // এলো: বিক্রয়ে হাতে ৩০ + ফেরত ৫০০। গেলো: বাজারে হাতে ৩০০ + ধার ২০০।
      expect(cash, (inflow: 530.0, outflow: 500.0));
    });
  });

  group('অ্যাকাউন্ট', () {
    test(
      'লগইন ছাড়া বাছা ধরন নতুন অ্যাকাউন্টে যায়, অন্যের অ্যাকাউন্টে নয়',
      () async {
        final types = UserTypeService.instance;
        await start();
        await types.set(UserType.job);
        await store.switchTo(a);
        expect(types.current, UserType.job);
        await types.set(UserType.student);
        await store.switchTo(b);
        expect(types.current, null);
        await store.switchTo(a);
        expect(types.current, UserType.student);
      },
    );

    test('লগআউটে লেখা হিসাব জিজ্ঞেস করে আনা যায়', () async {
      await start(phone: a);
      await store.addCustomer(name: 'পুরোনো');
      await store.switchTo(null);
      expect(store.all, isEmpty);
      final c = await store.addCustomer(name: 'অতিথি');
      final pr = await store.addProduct(name: 'ডাল', buyPrice: 1, sellPrice: 9);
      await store.addSale(
        product: store.productById(pr),
        productName: 'ডাল',
        quantity: 1,
        receivedAmount: 4,
        customerId: c,
      );
      await store.addExpense(category: 'বাজার', amount: 3);

      await store.switchTo(a);
      expect(store.all.map((c) => c.name), ['পুরোনো']);
      expect(store.guestRecords.value, 5);
      await store.importGuest(store.session);
      expect(store.guestRecords.value, 0);
      final guest = store.all.firstWhere((c) => c.name == 'অতিথি');
      expect(guest.balance, 5);
      expect(await store.expenseTotalAll(), 3);
      // আনা বিক্রয়ও খাতার সাথে জোড়া থাকে
      final s = (await store.salesBetween(
        DateTime(2000),
        DateTime(2100),
      )).single;
      expect(await store.deleteSale(s), true);
      expect(await balance(guest.id), 0);

      await store.switchTo(null);
      expect(store.all, isEmpty);
      await store.switchTo(a);
      expect(store.guestRecords.value, 0);
    });

    test('"এখন না" বললে মোছে না, পরের লগইনে আবার জিজ্ঞেস করে', () async {
      await start(phone: a);
      await store.switchTo(null);
      await store.addCustomer(name: 'অতিথি');
      await store.switchTo(b);
      await store.declineGuest();
      await store.init(phone: b);
      expect(store.guestRecords.value, 0);
      await store.switchTo(null);
      expect(store.all.single.name, 'অতিথি');
      await store.switchTo(a);
      expect(store.guestRecords.value, 1);
    });

    test('আগের অ্যাকাউন্টের কাজ নতুন অ্যাকাউন্টে লিখতে পারে না', () async {
      await start(phone: a);
      final old = store.session;
      await store.switchTo(b);
      await expectLater(
        store.forSession(old, () => store.addCustomer(name: 'x')),
        throwsA(isA<AccountSwitched>()),
      );
      expect(store.all, isEmpty);
    });
  });

  group('সিঙ্ক', () {
    late FakeServer server;
    setUp(() async {
      server = FakeServer();
      await start(phone: a, prefs: {'sync_token': a, 'sync_phone': a});
      await AuthService.instance.init();
      server.before = (_) async {};
    });

    test('চলার মাঝে অ্যাকাউন্ট বদলালে কারো ডাটা অন্যের কাছে যায় না', () async {
      await store.addCustomer(name: 'এ-র কাস্টমার');
      server.pull = {
        'customers': [
          {
            'uid': 'fromA', 'ledger': 'pabo', 'name': 'এ-র সার্ভার', //
            'phone': '', 'address': '', 'photo_hash': '',
            'created_at': 1, 'updated_at': 1, 'deleted': false,
          },
        ],
      };
      final atPull = Completer<void>(), go = Completer<void>();
      server.before = (path) async {
        if (path != '/sync/pull' || atPull.isCompleted) return;
        atPull.complete();
        await go.future;
      };
      await server.run(() async {
        await sync.init();
        await atPull.future; // এ-র pull মাঝপথে
        await AuthService.instance.logout();
        server.pull = {};
        expect(await sync.login(b, '12345'), null);
        await store.addCustomer(name: 'বি-র কাস্টমার');
        go.complete();
        await idle();
        await sync.syncNow();
        await idle();
      });
      expect(store.owner, b);
      await store.refresh();
      expect(store.all.map((c) => c.name), ['বি-র কাস্টমার']);
      expect(server.names(a), ['এ-র কাস্টমার']);
      expect(server.names(b).toSet(), {'বি-র কাস্টমার'});
    });

    test('লগআউটের পরে আসা লগইনের উত্তর উপেক্ষা হয়', () async {
      final go = Completer<void>();
      await server.run(() async {
        await sync.init();
        await idle();
        await AuthService.instance.logout();
        server.before = (p) =>
            p.startsWith('/auth') ? go.future : Future.value();
        final login = sync.login(b, '12345');
        await sync.logout();
        go.complete();
        expect(await login, isNotNull);
      });
      expect((store.owner, sync.loggedIn), (null, false));
    });

    test('ছবি ভাগে ভাগে যায় ও নামে; না নামা ছবি মুছে দেওয়া হয় না', () async {
      String photo(int i) =>
          'data:image/jpeg;base64,${base64Encode(List.filled(100 * 1024, i))}';
      for (var i = 0; i < 30; i++) {
        await store.addCustomer(name: 'c$i', photo: photo(i));
      }
      server.pull = {
        'customers': [
          for (var i = 0; i < 5; i++)
            {
              'uid': 'r$i', 'ledger': 'pabo', 'name': 'r$i', 'phone': '', //
              'address': '', 'created_at': 1, 'updated_at': 1, 'deleted': false,
              'photo_hash': md5.convert(utf8.encode(photo(i))).toString(),
            },
        ],
      };
      for (var i = 0; i < 4; i++) {
        server.photos['r$i'] = photo(i); // r4-এর ছবি সার্ভারে আর নেই
      }
      var fail = true;
      server.before = (path) async {
        if (path == '/sync/photos' && fail) throw const SocketException('x');
      };
      await server.run(() async {
        await sync.init();
        await idle();
        expect(server.sizes.length, greaterThan(1));
        expect(server.sizes.every((s) => s < 2 << 20), true);
        expect(server.names(a).length, 30);

        // ছবি নামার আগেই নাম বদল: push-এ ছবির ঘরই থাকে না
        server.pushed.clear();
        final r0 = store.all.firstWhere((c) => c.name == 'r0');
        await store.updateCustomer(r0.id, name: 'r0 নতুন', photo: r0.photo);
        await sync.syncNow();
        await idle();
        final sent = server.pushed[a]!.first['customers'][0] as Map;
        expect((sent['name'], sent.containsKey('photo')), ('r0 নতুন', false));

        fail = false;
        await sync.syncNow();
        await idle();
      });
      expect(await store.pendingPhotos(9), isEmpty);
      final got = store.all.where((c) => c.name.startsWith('r'));
      expect(got.where((c) => c.photo.isNotEmpty).length, 4);
      for (final c in got.where((c) => c.photo.isNotEmpty)) {
        expect(File(c.photo).existsSync(), true);
      }
    });
  });
}
