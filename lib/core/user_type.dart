import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';

/// ব্যবহারকারী কে — এ থেকে আয়-ব্যয়ের তৈরি ক্যাটেগরি আসে, আর দোকানের অংশ
/// (বিক্রয়, প্রোডাক্ট, লাভ) শুধু ব্যবসায়ীদের দেখানো হয়।
enum UserType {
  business(
    'ব্যবসায়ী / দোকানদার',
    'বিক্রয়, প্রোডাক্ট, লাভ-ক্ষতি আর বাকির খাতা',
    AppIcons.shop,
    income: ['অন্যান্য আয়', 'কমিশন', 'ভাড়া আয়'],
    expense: [
      'দোকান ভাড়া',
      'কর্মচারীর বেতন',
      'বিদ্যুৎ বিল',
      'পরিবহন',
      'মেরামত',
      'চা-নাস্তা',
      'অন্যান্য',
    ],
  ),
  job(
    'চাকরিজীবী',
    'বেতন, সংসার খরচ আর ধার-দেনার হিসাব',
    AppIcons.job,
    income: ['বেতন', 'বোনাস', 'ওভারটাইম', 'বাড়তি আয়', 'অন্যান্য'],
    expense: [
      'বাসা ভাড়া',
      'বাজার',
      'যাতায়াত',
      'বিদ্যুৎ-গ্যাস-পানি বিল',
      'মোবাইল-ইন্টারনেট',
      'চিকিৎসা',
      'সন্তানের পড়াশোনা',
      'বাড়িতে পাঠানো',
      'অন্যান্য',
    ],
  ),
  student(
    'ছাত্র-ছাত্রী',
    'হাত খরচ, পড়াশোনার খরচ আর ধার',
    AppIcons.student,
    income: [
      'হাত খরচ (বাসা থেকে)',
      'টিউশনি',
      'বৃত্তি',
      'পার্ট-টাইম',
      'অন্যান্য',
    ],
    expense: [
      'খাবার-নাস্তা',
      'যাতায়াত',
      'বই-খাতা',
      'কোচিং / টিউশন ফি',
      'হোস্টেল / মেস',
      'মোবাইল-ইন্টারনেট',
      'বিনোদন',
      'অন্যান্য',
    ],
  ),
  family(
    'গৃহিণী / পরিবার',
    'সংসারের আয়-ব্যয় আর পাওনা-দেনা',
    AppIcons.family,
    income: ['সংসার খরচের টাকা', 'বাড়তি আয়', 'সঞ্চয় থেকে', 'অন্যান্য'],
    expense: [
      'বাজার',
      'বাসা ভাড়া',
      'বিদ্যুৎ-গ্যাস-পানি বিল',
      'সন্তানের পড়াশোনা',
      'চিকিৎসা',
      'কাজের লোক',
      'উপহার / অনুষ্ঠান',
      'অন্যান্য',
    ],
  );

  const UserType(
    this.label,
    this.description,
    this.icon, {
    required this.income,
    required this.expense,
  });

  final String label;
  final String description;
  final IconData icon;

  /// নতুন ব্যবহারকারীর জন্য তৈরি আয়ের ক্যাটেগরি।
  final List<String> income;

  /// নতুন ব্যবহারকারীর জন্য তৈরি ব্যয়ের ক্যাটেগরি।
  final List<String> expense;

  /// দোকানের অংশ (বিক্রয়, প্রোডাক্ট, ক্রয়, লাভ) দেখাবে কি না।
  bool get isShop => this == business;

  static UserType? fromName(String? name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return null;
  }
}

/// কোন অ্যাকাউন্টে কোন ধরন বাছা হয়েছে — এই ফোনে অ্যাকাউন্ট ধরে রাখা হয়
/// (লগআউট অবস্থার জন্য আলাদা), আর লগইন থাকলে সার্ভারেও যায়।
class UserTypeService extends ChangeNotifier {
  UserTypeService._();
  static final UserTypeService instance = UserTypeService._();

  late SharedPreferences _prefs;
  String? _phone;

  /// সার্ভারে পাঠানোর হুক (SyncService বসায়) — লগইন না থাকলে কিছু করে না।
  Future<void> Function(UserType type)? onChanged;

  Future<void> init(String? phone) async {
    _prefs = await SharedPreferences.getInstance();
    _phone = phone;
  }

  static String _key(String? phone) => 'user_type:${phone ?? 'guest'}';

  /// এখনকার অ্যাকাউন্টের ধরন; null = এখনো জিজ্ঞেস করা হয়নি।
  UserType? get current => UserType.fromName(_prefs.getString(_key(_phone)));

  /// দোকানের অংশ দেখাবে কি না — বাছা না হলে আগের মতোই দেখায়।
  bool get isShop => current?.isShop ?? true;

  /// অ্যাকাউন্ট বদলালে (লগইন/লগআউট) সেই অ্যাকাউন্টের ধরন।
  /// লগইন ছাড়া অবস্থায় বাছা ধরন নতুন (ধরন না-বাছা) অ্যাকাউন্টে সাথে যায় —
  /// নইলে সাইন আপের পরই আবার জিজ্ঞেস করত। সার্ভারে আগে থেকে বাছা থাকলে
  /// [fromServer] পরে সেটাই বসায়। অন্য অ্যাকাউন্ট থেকে বদলালে কিছু যায় না।
  void switchTo(String? phone) {
    if (phone == _phone) return;
    final guest = _phone == null ? current : null;
    _phone = phone;
    if (phone != null && guest != null && current == null) {
      _prefs.setString(_key(phone), guest.name);
    }
    notifyListeners();
  }

  /// ব্যবহারকারী বাছলে — সার্ভারেও পাঠানো হয়।
  Future<void> set(UserType type) async {
    await _prefs.setString(_key(_phone), type.name);
    notifyListeners();
    await onChanged?.call(type);
  }

  /// সার্ভার থেকে আসা ধরন (লগইনের সময়)। খালি এলে লোকালেরটা সার্ভারে যায়।
  Future<void> fromServer(String phone, String? name) async {
    final remote = UserType.fromName(name);
    if (remote == null) {
      final local = UserType.fromName(_prefs.getString(_key(phone)));
      if (local != null && phone == _phone) await onChanged?.call(local);
      return;
    }
    await _prefs.setString(_key(phone), remote.name);
    if (phone == _phone) notifyListeners();
  }
}
