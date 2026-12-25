part of 'store.dart';

/// ক্যাটেগরি-ভিত্তিক সাধারণ ব্যয় (দোকান ভাড়া, বাজার ইত্যাদি) আর সাধারণ আয়
/// (বেতন, হাত খরচ ইত্যাদি) — একই টেবিল, `kind` দিয়ে আলাদা। প্রতিটা ফাংশনে
/// [income] না দিলে আগের মতো শুধু ব্যয়।
extension StoreExpenses on Store {
  static String _kind(bool income) => income ? 'income' : 'expense';

  Future<List<Expense>> expensesBetween(
    DateTime from,
    DateTime to, {
    bool income = false,
  }) async {
    final rows = await _db.query(
      'expenses',
      where: 'deleted = 0 AND kind = ? AND date >= ? AND date <= ?',
      whereArgs: [
        _kind(income),
        from.millisecondsSinceEpoch,
        to.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<List<Expense>> allExpenses({bool income = false}) async {
    final rows = await _db.query(
      'expenses',
      where: 'deleted = 0 AND kind = ?',
      whereArgs: [_kind(income)],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<double> expenseTotalBetween(
    DateTime from,
    DateTime to, {
    bool income = false,
  }) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses '
      'WHERE deleted = 0 AND kind = ? AND date >= ? AND date <= ?',
      [_kind(income), from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return ((rows.first['total'] as num?) ?? 0).toDouble();
  }

  Future<double> expenseTotalAll({bool income = false}) async {
    final rows = await _db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) AS total FROM expenses '
      'WHERE deleted = 0 AND kind = ?',
      [_kind(income)],
    );
    return ((rows.first['total'] as num?) ?? 0).toDouble();
  }

  /// ক্যাটেগরির তালিকা — আগে ব্যবহার করাগুলো (সাম্প্রতিক আগে), তারপর
  /// ব্যবহারকারীর ধরন অনুযায়ী তৈরি ক্যাটেগরি যেগুলো এখনো ব্যবহার হয়নি।
  Future<List<String>> expenseCategories({bool income = false}) async {
    final rows = await _db.rawQuery(
      'SELECT category, MAX(date) AS last_date FROM expenses '
      'WHERE deleted = 0 AND kind = ? GROUP BY category ORDER BY last_date DESC',
      [_kind(income)],
    );
    final used = rows.map((r) => r['category'] as String).toList();
    final type = UserTypeService.instance.current ?? UserType.business;
    final preset = income ? type.income : type.expense;
    return [...used, ...preset.where((c) => !used.contains(c))];
  }

  Future<void> addExpense({
    bool income = false,
    required String category,
    required double amount,
    DateTime? date,
    String note = '',
  }) async {
    await _db.insert(
      'expenses',
      _touch({
        'uid': Store.newUid(),
        'kind': _kind(income),
        'category': category.trim(),
        'amount': amount,
        'date': (date ?? DateTime.now()).millisecondsSinceEpoch,
        'note': note.trim(),
      }),
    );
    onLocalChange?.call();
    unawaited(scheduleDaily());
  }

  Future<void> updateExpense(
    Expense e, {
    required String category,
    required double amount,
    required DateTime date,
    String note = '',
  }) async {
    await _db.update(
      'expenses',
      _touch({
        'category': category.trim(),
        'amount': amount,
        'date': date.millisecondsSinceEpoch,
        'note': note.trim(),
      }),
      where: 'id = ?',
      whereArgs: [e.id],
    );
    onLocalChange?.call();
    unawaited(scheduleDaily());
  }

  Future<void> deleteExpense(Expense e) async {
    await _db.update(
      'expenses',
      _touch({'deleted': 1}),
      where: 'id = ?',
      whereArgs: [e.id],
    );
    onLocalChange?.call();
    unawaited(scheduleDaily());
  }
}
