import 'package:hisab_sathi/core/models/model_utils.dart';

/// ক্যাটেগরি-ভিত্তিক সাধারণ ব্যয় (দোকান ভাড়া, খাবার, বাজার ইত্যাদি) বা আয়
/// (বেতন, হাত খরচ ইত্যাদি) — প্রোডাক্ট ক্রয়-বিক্রয়ের সাথে সম্পর্কহীন।
class Expense {
  final int id;
  final String uid;

  /// true = আয়, false = ব্যয়।
  final bool isIncome;
  final String category;
  final double amount;
  final DateTime date;
  final String note;

  const Expense({
    required this.id,
    required this.uid,
    this.isIncome = false,
    required this.category,
    required this.amount,
    required this.date,
    this.note = '',
  });

  factory Expense.fromMap(Map<String, Object?> m) => Expense(
    id: m['id'] as int,
    uid: m['uid'] as String,
    isIncome: m['kind'] == 'income',
    category: m['category'] as String,
    amount: ((m['amount'] as num?) ?? 0).toDouble(),
    date: dateFromMillis(m['date'])!,
    note: (m['note'] as String?) ?? '',
  );
}
