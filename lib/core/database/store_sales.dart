part of 'store.dart';

/// বিক্রয় — সেভের সময় প্রোডাক্টের দাম স্ন্যাপশট নেওয়া হয়, আর বাকি থাকলে link করা
/// কাস্টমারের ledger-এ সাধারণ বাকি এন্ট্রি (`Entry(type: baki)`) যুক্ত হয়।
extension StoreSales on Store {
  Future<List<Sale>> salesBetween(DateTime from, DateTime to) async {
    final rows = await _db.query(
      'sales',
      where: 'deleted = 0 AND date >= ? AND date <= ?',
      whereArgs: [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Sale.fromMap).toList();
  }

  /// লাভ ক্যাশ-ভিত্তিক — [product] দিলে (receivedAmount - buyPrice*quantity),
  /// মানে যতটা টাকা আসলে হাতে এলো তার ভিত্তিতে, ক্যাটালগ sell price ধরে না।
  /// বাকি থাকা অংশ (কাস্টমারের ledger-এ যাওয়া) তাই এখনই লাভ হিসেবে ধরা হয় না —
  /// পরে আদায় হলেও এই সেলের লাভ এমনিতে আপডেট হবে না (সেটা তখন কাস্টমারের
  /// নিজের বাকি-পাওনার হিসাবে ধরা পড়ে, এই রিপোর্টে না)। [product] না দিলে
  /// (ফ্রি-টেক্সট নাম) buy price জানা থাকে না — তখন [manualProfit] দিলে সেটাই
  /// লাভ হিসেবে সেভ হয়, নইলে লাভ অজানা (null) থাকে ও রিপোর্টের SUM(profit)
  /// এটা বাদ দেয়। [discount] (ইচ্ছাকৃত ছাড়) ক্যাটালগ দাম থেকে বাদ যায় —
  /// এটা "বাকি" নয়, তাই কাস্টমারের ledger-এ যোগ হয় না; ছাড়ের পরেও যদি
  /// [customerId] দেওয়া থাকে ও বাকি থাকে, তখনই সেই কাস্টমারের ledger-এ বাকি
  /// এন্ট্রি হয়।
  Future<void> addSale({
    Product? product,
    required String productName,
    required double quantity,
    required double receivedAmount,
    double discount = 0,
    double? manualProfit,
    int? customerId,
    DateTime? date,
    String note = '',
  }) async {
    final qty = quantity > 0 ? quantity : 1.0;
    String customerUid = '';
    if (customerId != null) {
      customerUid =
          (await _db.query(
                'customers',
                columns: ['uid'],
                where: 'id = ?',
                whereArgs: [customerId],
              )).first['uid']
              as String;
    }
    final name = productName.trim().isEmpty ? 'আয়' : productName.trim();
    final unitSell = product?.sellPrice ?? ((receivedAmount + discount) / qty);
    final profit = product != null
        ? receivedAmount - product.buyPrice * qty
        : manualProfit;
    final saleDate = date ?? DateTime.now();
    final uid = Store.newUid();
    await _db.insert(
      'sales',
      _touch({
        'uid': uid,
        'product_id': product?.id,
        'product_uid': product?.uid ?? '',
        'product_name': product?.name ?? name,
        'unit_buy_price': product?.buyPrice ?? 0,
        'unit_sell_price': unitSell,
        'quantity': qty,
        'customer_id': customerId,
        'customer_uid': customerUid,
        'received_amount': receivedAmount,
        'discount': discount,
        'date': saleDate.millisecondsSinceEpoch,
        'note': note.trim(),
        'profit': profit,
      }),
    );
    await _syncSaleDue(
      saleUid: uid,
      customerId: customerId,
      customerUid: customerUid,
      due: unitSell * qty - discount - receivedAmount,
      date: saleDate,
      note: _dueNote(note, name),
    );
    onLocalChange?.call();
    // হোম/আয়-ব্যয় ট্যাব সাথে সাথে নতুন অঙ্ক দেখায়।
    _notify();
    unawaited(scheduleDaily());
  }

  /// আগের বিক্রয় এডিট — প্রোডাক্ট/কাস্টমার/নোট/সময়/পরিমাণ/টাকা বদলানো। সেভের সময়
  /// প্রথমবারের মতোই দাম ও লাভ স্ন্যাপশট নেওয়া হয়, আর কাস্টমারের খাতায় এই
  /// বিক্রয়ের বাকিটাও মিলিয়ে দেওয়া হয়। false = পুরোনো বিক্রয়ের বাকি খাতায় খুঁজে
  /// পাওয়া যায়নি (হাতে বদলানো হয়ে থাকতে পারে), নিজে মিলিয়ে নিতে হবে।
  Future<bool> updateSale(
    Sale s, {
    Product? product,
    required String productName,
    required double quantity,
    required double receivedAmount,
    double discount = 0,
    double? manualProfit,
    int? customerId,
    required DateTime date,
    String note = '',
  }) async {
    final qty = quantity > 0 ? quantity : 1.0;
    String customerUid = '';
    if (customerId != null) {
      customerUid =
          (await _db.query(
                'customers',
                columns: ['uid'],
                where: 'id = ?',
                whereArgs: [customerId],
              )).first['uid']
              as String;
    }
    final name = productName.trim().isEmpty ? 'আয়' : productName.trim();
    final unitSell = product?.sellPrice ?? ((receivedAmount + discount) / qty);
    final profit = product != null
        ? receivedAmount - product.buyPrice * qty
        : manualProfit;
    await _db.update(
      'sales',
      _touch({
        'product_id': product?.id,
        'product_uid': product?.uid ?? '',
        'product_name': product?.name ?? name,
        'unit_buy_price': product?.buyPrice ?? 0,
        'unit_sell_price': unitSell,
        'quantity': qty,
        'customer_id': customerId,
        'customer_uid': customerUid,
        'received_amount': receivedAmount,
        'discount': discount,
        'date': date.millisecondsSinceEpoch,
        'note': note.trim(),
        'profit': profit,
      }),
      where: 'id = ?',
      whereArgs: [s.id],
    );
    final ok = await _syncSaleDue(
      old: s,
      saleUid: s.uid,
      customerId: customerId,
      customerUid: customerUid,
      due: unitSell * qty - discount - receivedAmount,
      date: date,
      note: _dueNote(note, name),
    );
    onLocalChange?.call();
    // হোম/আয়-ব্যয় ট্যাব সাথে সাথে নতুন অঙ্ক দেখায়।
    _notify();
    unawaited(scheduleDaily());
    return ok;
  }

  /// বিক্রয় মোছা, সাথে কাস্টমারের খাতা থেকে এর বাকিও। false-এর মানে [updateSale]।
  Future<bool> deleteSale(Sale s) async {
    await _db.update(
      'sales',
      _touch({'deleted': 1}),
      where: 'id = ?',
      whereArgs: [s.id],
    );
    final ok = await _syncSaleDue(old: s, saleUid: s.uid, date: s.date);
    onLocalChange?.call();
    // হোম/আয়-ব্যয় ট্যাব সাথে সাথে নতুন অঙ্ক দেখায়।
    _notify();
    unawaited(scheduleDaily());
    return ok;
  }

  static const _minDue = 0.009;

  static String _dueNote(String note, String name) =>
      note.trim().isEmpty ? 'আয়: $name' : note.trim();

  /// [s] বিক্রয়ের বাকি এন্ট্রি। নতুনগুলোর uid-তেই বিক্রয়ের uid থাকে
  /// (`<sale>-due-<customer>`, তাই সিঙ্কে অন্য ফোনেও মেলে); আগেরগুলো
  /// কাস্টমার, সময় আর টাকা হুবহু মিলিয়ে খোঁজা হয়।
  Future<Map<String, Object?>?> _saleDueRow(Sale s) async {
    final linked = await _db.query(
      'entries',
      where: "customer_id = ? AND uid LIKE ? || '-due-%'",
      whereArgs: [s.customerId, s.uid],
      orderBy: 'deleted',
      limit: 1,
    );
    if (linked.isNotEmpty) return linked.first;
    final old = await _db.query(
      'entries',
      where:
          "customer_id = ? AND type = 'baki' AND deleted = 0 AND date = ? "
          "AND ABS(amount - ?) < 0.01 AND uid NOT LIKE '%-due-%'",
      whereArgs: [s.customerId, s.date.millisecondsSinceEpoch, s.due],
      limit: 1,
    );
    return old.firstOrNull;
  }

  /// কাস্টমারের খাতায় বিক্রয়ের বাকি ঠিক রাখা: নতুন হলে লেখে, বদলালে বদলায়,
  /// শোধ/মোছা/কাস্টমার বদল হলে সরায়। [due] ০ = কোনো বাকি থাকার কথা না।
  /// যা বদলায়নি তাতে হাত দেয় না — খাতায় হাতে করা সংশোধন যেন থেকে যায়।
  Future<bool> _syncSaleDue({
    Sale? old,
    required String saleUid,
    int? customerId,
    String customerUid = '',
    double due = 0,
    required DateTime date,
    String note = '',
  }) async {
    final hadDue = old != null && old.customerId != null && old.due > _minDue;
    final wantsDue = customerId != null && due > _minDue;
    if (!hadDue && !wantsDue) return true;

    final row = hadDue ? await _saleDueRow(old) : null;
    final dueChanged = hadDue && (old.due - due).abs() > _minDue;
    final sameCustomer = hadDue && old.customerId == customerId;
    final touched = <int>{};

    Future<void> edit(Object? id, Map<String, Object?> values) =>
        _db.update('entries', _touch(values), where: 'id = ?', whereArgs: [id]);

    if (hadDue && wantsDue && sameCustomer) {
      final oldNote = _dueNote(old.note, old.productName);
      final values = {
        if (dueChanged) ...{'amount': due, 'deleted': 0},
        if (old.date != date) 'date': date.millisecondsSinceEpoch,
        if (oldNote != note) 'note': note,
      };
      if (row != null && values.isNotEmpty) {
        await edit(row['id'], values);
        touched.add(customerId);
      }
      for (final id in touched) {
        await _afterChange(id);
      }
      return row != null || !dueChanged;
    }

    if (row != null && row['deleted'] == 0) {
      await edit(row['id'], {'deleted': 1});
      touched.add(old!.customerId!);
    }
    if (wantsDue) {
      final uid = '$saleUid-due-$customerUid';
      final values = {
        'amount': due,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'deleted': 0,
      };
      // এই কাস্টমারের কাছে আগে একবার থেকে থাকলে সেটাই ফিরিয়ে আনা হয়।
      final again = await _db.query(
        'entries',
        columns: ['id'],
        where: 'uid = ?',
        whereArgs: [uid],
      );
      if (again.isNotEmpty) {
        await edit(again.first['id'], values);
      } else {
        await _db.insert(
          'entries',
          _touch({
            ...values,
            'uid': uid,
            'customer_id': customerId,
            'customer_uid': customerUid,
            'type': EntryType.baki.name,
          }),
        );
      }
      touched.add(customerId);
    }
    for (final id in touched) {
      await _afterChange(id);
    }
    return !hadDue || row != null;
  }

  /// [from]-[to] এর মধ্যে মোট বিক্রয়, লাভ, আর ক্রয়ে ব্যয়।
  Future<({double sales, double profit, double purchaseCost})> profitBetween(
    DateTime from,
    DateTime to,
  ) async {
    final s = await _db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(unit_sell_price * quantity - discount), 0) AS sales,
        COALESCE(SUM(profit), 0) AS profit
      FROM sales WHERE deleted = 0 AND date >= ? AND date <= ?
    ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    final p = await _db.rawQuery(
      '''
      SELECT COALESCE(SUM(unit_cost * quantity), 0) AS cost
      FROM purchases WHERE deleted = 0 AND date >= ? AND date <= ?
    ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return (
      sales: (s.first['sales'] as num).toDouble(),
      profit: (s.first['profit'] as num).toDouble(),
      purchaseCost: (p.first['cost'] as num).toDouble(),
    );
  }

  /// দিনভিত্তিক লাভ (রিপোর্ট চার্টের জন্য), সাম্প্রতিক [days] দিন।
  Future<List<(DateTime, double)>> dailyProfit(int days) async {
    final from = DateUtils.dateOnly(
      DateTime.now().subtract(Duration(days: days - 1)),
    );
    final rows = await _db.rawQuery(
      '''
      SELECT date, profit
      FROM sales WHERE deleted = 0 AND date >= ?
    ''',
      [from.millisecondsSinceEpoch],
    );
    final byDay = <DateTime, double>{};
    for (var i = 0; i < days; i++) {
      byDay[DateUtils.addDaysToDate(from, i)] = 0;
    }
    for (final r in rows) {
      final day = DateUtils.dateOnly(
        DateTime.fromMillisecondsSinceEpoch(r['date'] as int),
      );
      byDay[day] = (byDay[day] ?? 0) + ((r['profit'] as num?) ?? 0).toDouble();
    }
    final sorted = byDay.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    return [for (final e in sorted) (e.key, e.value)];
  }

  /// প্রোডাক্ট-ভিত্তিক বিক্রয়/লাভ ব্রেকডাউন, [from]-[to] এর মধ্যে।
  Future<List<({String name, double sales, double profit})>> productBreakdown(
    DateTime from,
    DateTime to,
  ) async {
    final rows = await _db.rawQuery(
      '''
      SELECT product_name,
        SUM(unit_sell_price * quantity - discount) AS sales,
        COALESCE(SUM(profit), 0) AS profit
      FROM sales WHERE deleted = 0 AND date >= ? AND date <= ?
      GROUP BY product_name ORDER BY profit DESC
    ''',
      [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch],
    );
    return [
      for (final r in rows)
        (
          name: r['product_name'] as String,
          sales: (r['sales'] as num).toDouble(),
          profit: (r['profit'] as num).toDouble(),
        ),
    ];
  }
}
