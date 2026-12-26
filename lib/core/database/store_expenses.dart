part of 'store.dart';

/// এর কম বাকি = বাকি নেই (পয়সার ভগ্নাংশের ভুল এড়াতে)।
const _minExpenseDue = 0.009;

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

  /// [customerId] আর [due] দিলে বাকিটা সেই মানুষের খাতায় যায় — ব্যয়ে দেনা
  /// (দোকানে বাকি রেখে কেনা), আয়ে পাওনা (টাকা পরে পাবো)। পুরো [amount] তবুও
  /// আজকের আয়/ব্যয়; পরে শোধ হলে সেটা দিলাম/পেলাম, নতুন আয়/ব্যয় নয়।
  Future<void> addExpense({
    bool income = false,
    required String category,
    required double amount,
    DateTime? date,
    String note = '',
    int? customerId,
    double due = 0,
  }) async {
    final uid = Store.newUid();
    final when = date ?? DateTime.now();
    await _db.insert(
      'expenses',
      _touch({
        'uid': uid,
        'kind': _kind(income),
        'category': category.trim(),
        'amount': amount,
        'date': when.millisecondsSinceEpoch,
        'note': note.trim(),
      }),
    );
    await _syncExpenseDue(
      uid: uid,
      income: income,
      customerId: customerId,
      due: due,
      date: when,
      note: _expenseDueNote(income, category, note),
    );
    onLocalChange?.call();
    // হোম/আয়-ব্যয় ট্যাব সাথে সাথে নতুন অঙ্ক দেখায়।
    _notify();
    unawaited(scheduleDaily());
  }

  Future<void> updateExpense(
    Expense e, {
    required String category,
    required double amount,
    required DateTime date,
    String note = '',
    int? customerId,
    double due = 0,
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
    await _syncExpenseDue(
      uid: e.uid,
      income: e.isIncome,
      customerId: customerId,
      due: due,
      date: date,
      note: _expenseDueNote(e.isIncome, category, note),
    );
    onLocalChange?.call();
    // হোম/আয়-ব্যয় ট্যাব সাথে সাথে নতুন অঙ্ক দেখায়।
    _notify();
    unawaited(scheduleDaily());
  }

  Future<void> deleteExpense(Expense e) async {
    await _db.update(
      'expenses',
      _touch({'deleted': 1}),
      where: 'id = ?',
      whereArgs: [e.id],
    );
    // সাথে খাতার বাকিও সরে যায়।
    await _syncExpenseDue(uid: e.uid, income: e.isIncome, date: e.date);
    onLocalChange?.call();
    // হোম/আয়-ব্যয় ট্যাব সাথে সাথে নতুন অঙ্ক দেখায়।
    _notify();
    unawaited(scheduleDaily());
  }

  static String _expenseDueNote(bool income, String category, String note) =>
      note.trim().isNotEmpty
      ? note.trim()
      : '${income ? 'আয়' : 'ব্যয়'}: ${category.trim()}';

  /// আয়/ব্যয়ের বাকি — খাতার এন্ট্রি, যার uid-তেই আয়/ব্যয়ের uid
  /// (`<uid>-due-<customer>`), বিক্রয়ের বাকির মতো। তাই আলাদা কলাম বা
  /// মাইগ্রেশন লাগে না, আর সিঙ্কে অন্য ফোনেও জোড়াটা ঠিক থাকে।
  Future<List<Map<String, Object?>>> _expenseDueRows(String uid) =>
      _db.query('entries', where: "uid LIKE ? || '-due-%'", whereArgs: [uid]);

  /// খাতায় বাকি ঠিক রাখা: যা চাওয়া তা লেখা/বদলানো, বাকি সব জোড়া এন্ট্রি মোছা।
  /// [due] ০ বা [customerId] null = কোনো বাকি নেই।
  Future<void> _syncExpenseDue({
    required String uid,
    required bool income,
    int? customerId,
    double due = 0,
    required DateTime date,
    String note = '',
  }) async {
    final rows = await _expenseDueRows(uid);
    final wants = customerId != null && due > _minExpenseDue;
    String? targetUid;
    if (wants) {
      final c = (await _db.query(
        'customers',
        columns: ['uid'],
        where: 'id = ?',
        whereArgs: [customerId],
      )).first;
      targetUid = '$uid-due-${c['uid']}';
    }
    if (rows.isEmpty && !wants) return;
    final touched = <int>{};
    for (final r in rows) {
      if (r['uid'] == targetUid || r['deleted'] == 1) continue;
      await _db.update(
        'entries',
        _touch({'deleted': 1}),
        where: 'id = ?',
        whereArgs: [r['id']],
      );
      touched.add(r['customer_id'] as int);
    }
    if (wants) {
      final values = {
        'amount': due,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'deleted': 0,
      };
      final existing = rows.where((r) => r['uid'] == targetUid).firstOrNull;
      if (existing == null) {
        await _db.insert(
          'entries',
          _touch({
            ...values,
            'uid': targetUid,
            'customer_id': customerId,
            'customer_uid': targetUid!.split('-due-').last,
            // ব্যয়ের বাকি = মাল/সেবা "পেলাম", টাকা দিইনি → দেনা।
            // আয়ের বাকি = কাজ "দিলাম", টাকা পাইনি → পাওনা।
            'type': (income ? EntryType.baki : EntryType.joma).name,
          }),
        );
        touched.add(customerId);
      } else if ((existing['amount'] as num) != due ||
          existing['date'] != date.millisecondsSinceEpoch ||
          existing['note'] != note ||
          existing['deleted'] != 0) {
        await _db.update(
          'entries',
          _touch(values),
          where: 'id = ?',
          whereArgs: [existing['id']],
        );
        touched.add(customerId);
      }
    }
    for (final id in touched) {
      await _afterChange(id);
    }
  }

  /// আয়/ব্যয়ের uid → (কার কাছে, কত বাকি) — তালিকা আর এডিট শিটের জন্য।
  Future<Map<String, ({int customerId, double due})>> expenseDues() async {
    final rows = await _db.rawQuery(
      "SELECT e.uid, e.customer_id, e.amount FROM entries e "
      "JOIN expenses x ON e.uid LIKE x.uid || '-due-%' "
      "WHERE e.deleted = 0 AND x.deleted = 0",
    );
    return {
      for (final r in rows)
        (r['uid'] as String).split('-due-').first: (
          customerId: r['customer_id'] as int,
          due: (r['amount'] as num).toDouble(),
        ),
    };
  }
}
