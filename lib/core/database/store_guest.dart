part of 'store.dart';

/// লগআউট অবস্থায় লেখা হিসাব (আলাদা ফাইলে থাকে) লগইন করা অ্যাকাউন্টে আনা।
/// নিজে থেকে আনা হয় না — ফোনটা অন্য কারো হাতে থাকতে লেখা হতে পারে।
extension StoreGuest on Store {
  static const _tables = [
    'customers',
    'entries',
    'contact_logs',
    'products',
    'sales',
    'purchases',
    'expenses',
  ];

  Future<void> _countGuestRecords() async {
    var n = 0;
    if (owner != null &&
        _openFile != Store._guestFile &&
        !(_prefs.getBool(Store._kGuestDeclined) ?? false) &&
        await databaseExists(await _path(Store._guestFile))) {
      final guest = await _openFileDb(Store._guestFile);
      try {
        for (final t in _tables.where((t) => t != 'contact_logs')) {
          final r = await guest.rawQuery(
            'SELECT COUNT(*) AS n FROM $t WHERE deleted = 0',
          );
          n += r.first['n'] as int;
        }
      } finally {
        await guest.close();
      }
    }
    guestRecords.value = n;
  }

  /// "এখন না" — পরের বার লগআউট করে লগইন না করা পর্যন্ত আর জিজ্ঞেস করা হয় না।
  /// হিসাবগুলো মোছে না, লগআউট করলে আগের মতোই দেখা যায়।
  Future<void> declineGuest() async {
    await _prefs.setBool(Store._kGuestDeclined, true);
    guestRecords.value = 0;
  }

  /// অতিথি খাতার সব হিসাব [session]-এর অ্যাকাউন্টে এনে অতিথি খাতা খালি করে।
  /// মাঝপথে বন্ধ হলে আবার চালানো নিরাপদ — uid মিললে দ্বিতীয়বার বসে না।
  Future<void> importGuest(int session) => forSession(session, () async {
    final path = await _path(Store._guestFile);
    final guest = await _openFileDb(Store._guestFile);
    final Map<String, List<Map<String, Object?>>> rows;
    try {
      rows = {
        for (final t in _tables)
          t: await guest.query(t, where: 'deleted = 0', orderBy: 'id'),
      };
    } finally {
      await guest.close();
    }
    await _db.transaction((txn) async {
      // অতিথি খাতার id → (এই খাতার id, uid)
      final customers = <Object?, (int, String)>{};
      final products = <Object?, (int, String)>{};

      Future<int> put(String table, Map<String, Object?> row) async {
        final same = await txn.query(
          table,
          columns: ['id'],
          where: 'uid = ?',
          whereArgs: [row['uid']],
        );
        if (same.isNotEmpty) return same.first['id'] as int;
        return txn.insert(table, {...row, 'dirty': 1}..remove('id'));
      }

      for (final r in rows['customers']!) {
        final uid = r['uid'] as String;
        customers[r['id']] = (await put('customers', r), uid);
      }
      for (final r in rows['products']!) {
        final uid = r['uid'] as String;
        products[r['id']] = (await put('products', r), uid);
      }
      for (final t in ['entries', 'contact_logs']) {
        for (final r in rows[t]!) {
          final c = customers[r['customer_id']];
          if (c != null) await put(t, {...r, 'customer_id': c.$1});
        }
      }
      for (final r in rows['sales']!) {
        await put('sales', {
          ...r,
          'product_id': products[r['product_id']]?.$1,
          'product_uid': products[r['product_id']]?.$2 ?? '',
          'customer_id': customers[r['customer_id']]?.$1,
          'customer_uid': customers[r['customer_id']]?.$2 ?? '',
        });
      }
      for (final r in rows['purchases']!) {
        final p = products[r['product_id']];
        if (p != null) await put('purchases', {...r, 'product_id': p.$1});
      }
      for (final r in rows['expenses']!) {
        await put('expenses', r);
      }
    });
    await deleteDatabase(path);
    guestRecords.value = 0;
    await refresh();
    await refreshProducts();
    await rescheduleAll();
    logsChanged.value++;
    onLocalChange?.call();
  });
}
