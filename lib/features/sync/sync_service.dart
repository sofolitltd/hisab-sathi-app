import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/sync/sync_api.dart';
import 'package:hisab_sathi/features/sync/sync_pin_store.dart';

typedef _Row = Map<String, Object?>;

/// লোকাল SQLite ↔ অনলাইন সার্ভার সিঙ্ক। অ্যাপ আগের মতো অফলাইনেই চলে;
/// ইন্টারনেট থাকলে `dirty` রেকর্ড পাঠায়, আর সার্ভারের নতুন পরিবর্তন নামায়।
class SyncService extends ChangeNotifier {
  SyncService._();
  static final SyncService instance = SyncService._();

  static const _kToken = 'sync_token';
  static const _kPhone = 'sync_phone';
  static const _kCursor = 'sync_cursor';
  static const _kLastAt = 'sync_last_at';
  static const _kLastPushed = 'sync_last_pushed';
  static const _kLastPulled = 'sync_last_pulled';

  /// সার্ভার যোগাযোগের ইতিহাস রাখতে পারে কি না (pull-এ `logs` এলে বোঝা যায়)।
  /// পুরোনো সার্ভারে পাঠালে চুপচাপ হারিয়ে যেত, তাই তার আগে পাঠানো হয় না।
  static const _kLogsOk = 'sync_logs_ok';
  static const _chunk = 200;

  /// এক রিকুয়েস্টের সর্বোচ্চ মাপ (Vercel-এর সীমা ৪.৫ MB, ধীর নেটের জন্য আরও কম)।
  static const _maxBytes = 1500 * 1024;

  late SharedPreferences _prefs;
  Timer? _debounce;
  bool _again = false;

  /// অ্যাপ সামনে খোলা কি না — খোলা থাকলে মাঝে মাঝে অন্য ফোনের বদল নামানো হয়।
  bool _foreground = true;

  /// নেট না পেলে আবার চেষ্টার টাইমার — ১৫ সে, ৩০ সে, ১ মি, তারপর ২ মি পরপর।
  Timer? _retry;
  int _failures = 0;

  /// এর চেয়ে পুরোনো হলে অ্যাপ সামনে এলেই আবার সিঙ্ক।
  static const _resumeAfter = Duration(seconds: 30);

  /// অ্যাপ খোলা থাকলে এত পরপর অন্য ফোনের বদল নামানো (কিছু না বদলালেও)।
  static const _pullEvery = Duration(minutes: 5);

  // অ্যাপ চলাকালীন লিসেনার টিকিয়ে রাখার জন্য রেফারেন্স।
  // ignore: unused_field
  AppLifecycleListener? _lifecycle;

  String? token;
  String? phone;
  bool syncing = false;
  String? error;
  DateTime? lastSyncAt;

  /// শেষ সফল সিঙ্কে কতগুলো রেকর্ড পাঠানো ও নামানো হয়েছে।
  int lastPushed = 0;
  int lastPulled = 0;
  int pending = 0;

  bool get loggedIn => token != null;

  /// অ্যাকাউন্ট/ডাটাবেস বদলালে বাকি থাকা সিঙ্কের সংখ্যা নতুন করে গোনা।
  Future<void> refreshPending() async {
    pending = await Store.instance.pendingSyncCount();
    notifyListeners();
  }

  int get _cursor => _prefs.getInt(_kCursor) ?? 0;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    token = _prefs.getString(_kToken);
    phone = _prefs.getString(_kPhone);
    final at = _prefs.getInt(_kLastAt);
    lastSyncAt = at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
    lastPushed = _prefs.getInt(_kLastPushed) ?? 0;
    lastPulled = _prefs.getInt(_kLastPulled) ?? 0;
    Store.instance.onLocalChange = schedule;
    UserTypeService.instance.onChanged = _pushUserType;
    pending = await Store.instance.pendingSyncCount();
    // ইন্টারনেট না থাকলে আবার চেষ্টা, আর অ্যাপ খোলা থাকলে মাঝে মাঝে নামানো।
    Timer.periodic(const Duration(minutes: 2), (_) {
      if (!loggedIn) {
        retryConnect();
      } else if (pending > 0 ||
          error != null ||
          (_foreground && _stale(_pullEvery))) {
        syncNow();
      }
    });
    _lifecycle = AppLifecycleListener(
      // অন্য ফোনে লেখা হিসাব অ্যাপ খুললেই চলে আসে।
      onResume: () {
        _foreground = true;
        if (loggedIn && _stale(_resumeAfter)) unawaited(syncNow());
      },
      // বন্ধ/পেছনে যাওয়ার আগে জমে থাকা হিসাব তখনই পাঠানো — ২ সেকেন্ড
      // অপেক্ষার মধ্যে অ্যাপ বন্ধ হলে আর ঝুলে থাকে না।
      onHide: () {
        _foreground = false;
        if (loggedIn && pending > 0) {
          _debounce?.cancel();
          unawaited(syncNow());
        }
      },
    );
    notifyListeners();
    if (loggedIn) {
      unawaited(syncNow());
    } else {
      unawaited(retryConnect());
    }
  }

  /// পাতা টেনে রিফ্রেশ — ফোনের হিসাব আবার পড়া, আর লগইন থাকলে সিঙ্কও।
  Future<void> pullToRefresh() async {
    await Store.instance.refresh();
    if (loggedIn) await syncNow();
  }

  bool _stale(Duration d) =>
      lastSyncAt == null || DateTime.now().difference(lastSyncAt!) > d;

  /// নেট না পেলে ধীরে ধীরে দূরত্ব বাড়িয়ে আবার চেষ্টা।
  void _retryLater() {
    _retry?.cancel();
    final seconds = [15, 30, 60, 120][_failures.clamp(0, 3)];
    _failures++;
    _retry = Timer(Duration(seconds: seconds), syncNow);
  }

  /// পরিবর্তনের একটু পরে একবারে সিঙ্ক (বারবার সেভে বারবার রিকুয়েস্ট এড়াতে)।
  void schedule() {
    pending++;
    notifyListeners();
    if (!loggedIn) return;
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), syncNow);
  }

  /// সফল হলে null, নইলে বাংলা ত্রুটির বার্তা।
  Future<String?> login(String phone, String pin) =>
      _auth('/auth/login', phone, pin, cancelAuth());

  Future<String?> register(String phone, String pin) =>
      _auth('/auth/register', phone, pin, cancelAuth());

  int _attempt = 0;
  static const _cancelled = 'লগইন বাতিল হয়েছে';

  /// চলমান লগইন বাতিল করে নতুন চেষ্টার নম্বর দেয়। লগআউট বা অন্য অ্যাকাউন্টে
  /// ঢোকার পরে আগের চেষ্টার উত্তর এলে যেন আবার আগের অ্যাকাউন্টে ফিরে না যায়।
  int cancelAuth() => ++_attempt;

  static const _existsMsg = 'এই নম্বরে আগেই অ্যাকাউন্ট আছে';

  /// অ্যাপে লগইন করা নম্বর; সার্ভারে সংযোগের ফর্মে আগে থেকে বসে।
  String? hintPhone;
  String? get savedPhone => _prefs.getString(_kPhone) ?? hintPhone;

  /// অ্যাপের লগইনের পরে একই নম্বর ও PIN দিয়ে সার্ভারে সংযোগ: অ্যাকাউন্ট না থাকলে
  /// খোলে, থাকলে লগইন করে। ব্যর্থ হলে ত্রুটি দেখায় (অফলাইনে চুপচাপ পরে আবার চেষ্টা)।
  Future<String?> connect(String phone, String pin, {int? attempt}) async {
    final n = attempt ?? cancelAuth();
    hintPhone = phone;
    var err = await _auth('/auth/register', phone, pin, n);
    if (err == _existsMsg) err = await _auth('/auth/login', phone, pin, n);
    if (n != _attempt) return _cancelled;
    if (err == null) {
      await SyncPinStore.save(pin);
    } else if (err == offlineMsg) {
      // অফলাইনে PIN রেখে দেওয়া হয়, ইন্টারনেট এলে নিজে সংযোগ হবে।
      await SyncPinStore.save(pin);
    } else {
      // PIN ভুল/বদলে গেছে — পুরোনোটা রেখে লাভ নেই, নতুন করে চাওয়া হবে।
      await SyncPinStore.clear();
    }
    if (err != null) {
      error = err;
      notifyListeners();
    }
    return err;
  }

  bool _connecting = false;

  /// সংরক্ষিত PIN দিয়ে চুপচাপ সংযোগ (টোকেন না থাকলে বা মেয়াদ শেষ হলে)।
  /// PIN না থাকলে কিছু করে না — তখন শিটে PIN চাওয়া হয়।
  Future<void> retryConnect() async {
    if (loggedIn || _connecting || syncing) return;
    final ph = AuthService.instance.account?.phone ?? phone;
    if (ph == null) return;
    _connecting = true;
    final attempt = _attempt;
    try {
      final pin = await SyncPinStore.read();
      if (pin != null) await connect(ph, pin, attempt: attempt);
    } catch (_) {
    } finally {
      _connecting = false;
    }
  }

  /// সংযুক্ত থাকলে সার্ভারে PIN বদলায়। সংযুক্ত না থাকলে কিছু করে না।
  Future<String?> changePin(String oldPin, String newPin) async {
    if (!loggedIn) {
      await SyncPinStore.save(newPin);
      return null;
    }
    try {
      await _send(
        'POST',
        '/auth/change-pin',
        body: {'old_pin': oldPin, 'new_pin': newPin},
      );
      await SyncPinStore.save(newPin);
      return null;
    } on ApiError catch (e) {
      return e.message;
    } catch (_) {
      return 'PIN বদলাতে ইন্টারনেট লাগবে। ইন্টারনেট চালু করে আবার চেষ্টা করুন';
    }
  }

  /// সার্ভারে [path] (`/account/wipe` বা `/account/delete`) PIN দিয়ে চালায়।
  /// সফল হলে null, নইলে বাংলা বার্তা। সংযোগ না থাকলে কিছু করে না।
  Future<String?> accountAction(String path, String pin) async {
    if (!loggedIn) {
      return 'অনলাইন সংযোগ চালু নেই। ইন্টারনেট চালু করে একটু পরে আবার চেষ্টা করুন';
    }
    _debounce?.cancel();
    try {
      await _send('POST', path, body: {'pin': pin});
      return null;
    } on ApiError catch (e) {
      return e.message;
    } catch (_) {
      return offlineMsg;
    }
  }

  Future<String?> _auth(
    String path,
    String phone,
    String pin,
    int attempt,
  ) async {
    if (attempt != _attempt) return _cancelled;
    try {
      final res = await _send(
        'POST',
        path,
        body: {'phone': phone, 'pin': pin},
        authed: false,
      );
      if (attempt != _attempt) return _cancelled;
      final changedUser = _prefs.getString(_kPhone) != res['phone'];
      _debounce?.cancel();
      // আগে ওই অ্যাকাউন্টের নিজের ডাটাবেসে যাওয়া — নইলে এই ফোনে খোলা অন্য
      // অ্যাকাউন্টের খাতা নতুন অ্যাকাউন্টের সার্ভারে চলে যেত।
      token = null;
      await Store.instance.switchTo(res['phone'] as String);
      if (attempt != _attempt) return _cancelled;
      token = res['token'] as String;
      this.phone = res['phone'] as String;
      await _prefs.setString(_kToken, token!);
      await _prefs.setString(_kPhone, this.phone!);
      // নতুন অ্যাকাউন্ট হলে এই ফোনের সব ডাটা সেখানে যাবে, আর নতুন করে নামানো হবে।
      if (changedUser) {
        await _prefs.setInt(_kCursor, 0);
        await Store.instance.markAllDirty();
      }
      pending = await Store.instance.pendingSyncCount();
      error = null;
      notifyListeners();
      unawaited(
        UserTypeService.instance.fromServer(
          this.phone!,
          res['user_type'] as String?,
        ),
      );
      // সিঙ্ক শিট থেকে সরাসরি সংযোগ হলেও অ্যাপের লগইন অবস্থা মিলিয়ে রাখা —
      // নইলে ব্যাকআপ আসলে চালু থাকলেও প্রোফাইলে "লগইন করা নেই" দেখায়।
      unawaited(AuthService.instance.syncLoggedIn(this.phone!, pin));
      unawaited(syncNow());
      return null;
    } on ApiError catch (e) {
      return e.message;
    } catch (_) {
      return offlineMsg;
    }
  }

  /// "আপনি কে?" বাছাই সার্ভারে রাখা, যাতে অন্য ফোনেও একই থাকে। পুরোনো
  /// সার্ভার বা ইন্টারনেট না থাকলে চুপচাপ বাদ — পরের লগইনে আবার যায়।
  Future<void> _pushUserType(UserType type) async {
    if (!loggedIn) return;
    try {
      await _send('POST', '/auth/profile', body: {'user_type': type.name});
    } catch (_) {}
  }

  /// লগআউট করলে এই ফোনের ডাটা মোছে না।
  Future<void> logout() async {
    cancelAuth();
    _debounce?.cancel();
    token = null;
    error = null;
    lastSyncAt = null;
    lastPushed = lastPulled = 0;
    await SyncPinStore.clear();
    await _dropToken();
  }

  /// টোকেন ফেলে দেয়, কিন্তু সংরক্ষিত PIN রাখে (মেয়াদ শেষ হলে নিজে আবার লগইন)।
  Future<void> _dropToken() async {
    token = null;
    await _prefs.remove(_kToken);
    notifyListeners();
  }

  Future<void> syncNow() async {
    if (!loggedIn) return;
    if (syncing) {
      _again = true;
      return;
    }
    final store = Store.instance;
    // পুরো সিঙ্কটা এই অ্যাকাউন্টের টোকেন আর ডাটাবেসেই বাঁধা। মাঝখানে অ্যাকাউন্ট
    // বদলালে forSession থামিয়ে দেয়, কিছুই অন্য অ্যাকাউন্টে যায় না।
    if (store.owner != phone) return;
    final session = store.session;
    final token = this.token!;
    bool current() => store.session == session && this.token == token;

    syncing = true;
    error = null;
    notifyListeners();
    try {
      final logsOk = _prefs.getBool(_kLogsOk) ?? false;
      final d = await store.forSession(session, store.dirtyRows);
      var pushed = 0;
      for (final (table, key, rows, toJson)
          in <(String, String, List<_Row>, FutureOr<_Row> Function(_Row))>[
            ('customers', 'customers', d.customers, customerJson),
            ('entries', 'entries', d.entries, entryJson),
            if (logsOk) ('contact_logs', 'logs', d.logs, logJson),
            ('products', 'products', d.products, productJson),
            ('sales', 'sales', d.sales, saleJson),
            ('purchases', 'purchases', d.purchases, purchaseJson),
            ('expenses', 'expenses', d.expenses, expenseJson),
          ]) {
        await _push(session, token, table, key, rows, toJson);
        pushed += rows.length;
      }

      final res = await _request(
        token,
        'GET',
        '/sync/pull?since=$_cursor&photos=0',
      );
      List list(String key) => (res[key] as List?) ?? const [];
      await store.forSession(session, () async {
        await store.applyRemote(
          list('customers'),
          list('entries'),
          list('logs'),
          list('products'),
          list('sales'),
          list('purchases'),
          list('expenses'),
        );
        await _prefs.setInt(_kCursor, res['cursor'] as int);
      });
      if (!logsOk && res.containsKey('logs')) {
        // সার্ভার নতুন — জমে থাকা ইতিহাস পরের সিঙ্কেই যাবে
        await _prefs.setBool(_kLogsOk, true);
        _again = true;
      }
      await _pullPhotos(session, token);

      if (current()) {
        _failures = 0;
        _retry?.cancel();
        lastSyncAt = DateTime.now();
        lastPushed = pushed;
        lastPulled = [
          'customers',
          'entries',
          'logs',
          'products',
          'sales',
          'purchases',
          'expenses',
        ].fold(0, (n, k) => n + list(k).length);
        await _prefs.setInt(_kLastAt, lastSyncAt!.millisecondsSinceEpoch);
        await _prefs.setInt(_kLastPushed, lastPushed);
        await _prefs.setInt(_kLastPulled, lastPulled);
      }
    } on AccountSwitched {
      // অন্য অ্যাকাউন্টে চলে গেছে — বাকিটা এই অ্যাকাউন্টে ফিরলে হবে।
    } on ApiError catch (e) {
      if (current()) {
        error = e.message;
        if (e.unauthorized) {
          await _dropToken();
          // syncing শেষ না হলে retryConnect কিছু করে না, তাই finally-র পরে।
          Timer.run(retryConnect);
        }
      }
    } catch (_) {
      if (current()) {
        error = offlineMsg;
        _retryLater();
      }
    } finally {
      syncing = false;
      pending = await store.pendingSyncCount();
      notifyListeners();
    }
    if (_again) {
      _again = false;
      unawaited(syncNow());
    }
  }

  /// [rows] ছোট ছোট ভাগে পাঠায় — সর্বোচ্চ [_chunk] রেকর্ড বা [_maxBytes]। প্রতিটা
  /// ভাগ পৌঁছালেই চিহ্ন দেয়, তাই মাঝপথে নেট গেলে আবার শুরু থেকে পাঠাতে হয় না।
  Future<void> _push(
    int session,
    String token,
    String table,
    String key,
    List<_Row> rows,
    FutureOr<_Row> Function(_Row) toJson,
  ) async {
    var json = <Map<String, Object?>>[];
    var sent = <Map<String, Object?>>[];
    var bytes = 0;

    Future<void> flush() async {
      if (sent.isEmpty) return;
      // অ্যাকাউন্ট বদলে গেলে আর পাঠানোর দরকার নেই।
      await Store.instance.forSession(session, () async {});
      await _request(token, 'POST', '/sync/push', body: {key: json});
      final done = sent;
      await Store.instance.forSession(
        session,
        () => Store.instance.markPushed(table, done),
      );
      json = [];
      sent = [];
      bytes = 0;
    }

    for (final r in rows) {
      final j = await toJson(r);
      final size = utf8.encode(jsonEncode(j)).length;
      if (sent.length >= _chunk || bytes + size > _maxBytes) await flush();
      json.add(j);
      sent.add(r);
      bytes += size;
    }
    await flush();
  }

  /// নতুন ছবিগুলো ভাগে ভাগে নামায়। কোনগুলো বাকি তা ডাটাবেসে থাকে, তাই মাঝপথে
  /// থামলে পরের সিঙ্কে বাকিগুলো আসে।
  Future<void> _pullPhotos(int session, String token) async {
    final store = Store.instance;
    while (true) {
      final uids = await store.forSession(
        session,
        () => store.pendingPhotos(50),
      );
      if (uids.isEmpty) return;
      final res = await _request(
        token,
        'POST',
        '/sync/photos',
        body: {'uids': uids},
      );
      final done = (res['done'] as List).cast<String>();
      if (done.isEmpty) return;
      await store.forSession(
        session,
        () => store.applyPhotos(done, {
          for (final p in (res['photos'] as List).cast<Map<String, dynamic>>())
            p['uid'] as String: p['photo'] as String,
        }),
      );
    }
  }

  /// সিঙ্কের রিকুয়েস্ট — ছবিসহ ধীর নেটে সময় লাগে, তাই বেশি অপেক্ষা।
  Future<Map<String, dynamic>> _request(
    String token,
    String method,
    String path, {
    Map<String, Object?>? body,
  }) => apiRequest(
    method,
    path,
    body: body,
    token: token,
    timeout: const Duration(seconds: 60),
  );

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authed = true,
  }) => apiRequest(method, path, body: body, token: authed ? token : null);
}
