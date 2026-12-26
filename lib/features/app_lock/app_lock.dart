import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// অ্যাপ লক — অ্যাপ খুললে (বা কিছুক্ষণ বাইরে থেকে ফিরলে) ফোনের নিজের লক
/// (আঙুলের ছাপ, মুখ, প্যাটার্ন বা PIN) চায়। আলাদা PIN নেই, তাই ভুলে যাওয়ার
/// ভয়ও নেই — ফোনের লক যিনি জানেন তিনিই খুলতে পারবেন।
class AppLock extends ChangeNotifier with WidgetsBindingObserver {
  AppLock._();
  static final AppLock instance = AppLock._();

  static const _kOn = 'app_lock_on';

  /// এর চেয়ে বেশি সময় বাইরে থাকলে আবার লক হয় (ক্যামেরা/শেয়ার থেকে ঝটপট
  /// ফিরলে বারবার চাইবে না)।
  static const _grace = Duration(minutes: 1);

  final _auth = LocalAuthentication();
  late SharedPreferences _prefs;

  /// এই ফোনে অ্যাপ লক চালানো যায় কি না (অ্যান্ড্রয়েড ৯+; ওয়েবে না)।
  bool available = false;
  bool enabled = false;
  bool locked = false;
  bool _authenticating = false;
  DateTime? _leftAt;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        // ৮ বা তার আগের অ্যান্ড্রয়েডে AppCompat থিম ছাড়া বায়োমেট্রিক ডায়ালগ ক্র্যাশ করে।
        final sdk = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
        available = sdk >= 28;
      } catch (_) {}
    }
    enabled = available && (_prefs.getBool(_kOn) ?? false);
    locked = enabled;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!enabled || _authenticating) return;
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _leftAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final left = _leftAt;
      _leftAt = null;
      if (left != null && DateTime.now().difference(left) > _grace) {
        locked = true;
        notifyListeners();
      }
    }
  }

  /// ফোনের লক দিয়ে যাচাই। সফল হলে true।
  Future<bool> _verify(String reason) async {
    if (_authenticating) return false;
    _authenticating = true;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    } finally {
      _authenticating = false;
      _leftAt = null;
    }
  }

  Future<void> unlock() async {
    if (await _verify('হিসাব সাথী খুলতে ফোনের লক দিন')) {
      locked = false;
      notifyListeners();
    }
  }

  /// চালু/বন্ধ — দুটোতেই আগে ফোনের লক দিয়ে যাচাই করে। সফল হলে null, নইলে
  /// বাংলা বার্তা।
  Future<String?> setEnabled(bool on) async {
    if (!available) return 'এই ফোনে অ্যাপ লক চলবে না';
    if (on && !await _auth.isDeviceSupported()) {
      return 'ফোনে স্ক্রিন লক (আঙুলের ছাপ, প্যাটার্ন বা PIN) চালু নেই। '
          'আগে ফোনের সেটিংস থেকে চালু করুন';
    }
    final ok = await _verify(
      on
          ? 'অ্যাপ লক চালু করতে ফোনের লক দিন'
          : 'অ্যাপ লক বন্ধ করতে ফোনের লক দিন',
    );
    if (!ok) return 'যাচাই হয়নি — অ্যাপ লক ${on ? 'চালু' : 'বন্ধ'} হয়নি';
    enabled = on;
    await _prefs.setBool(_kOn, on);
    notifyListeners();
    return null;
  }
}
