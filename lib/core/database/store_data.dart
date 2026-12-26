part of 'store.dart';

/// পুরো খাতা নিয়ে কাজ: সব হিসাব মোছা আর এক্সপোর্টের জন্য পড়া।
extension StoreData on Store {
  static const _allTables = [
    'contact_logs',
    'entries',
    'sales',
    'purchases',
    'expenses',
    'products',
    'customers',
  ];

  /// এই খাতায় কয়টা হিসাব আছে (মোছা বা এক্সপোর্টের আগে দেখাতে)।
  Future<int> recordCount() async {
    var n = 0;
    for (final t in _allTables.where((t) => t != 'contact_logs')) {
      final r = await _db.rawQuery(
        'SELECT COUNT(*) AS n FROM $t WHERE deleted = 0',
      );
      n += r.first['n'] as int;
    }
    return n;
  }

  /// এই খাতার সব হিসাব ফোন থেকে চিরতরে মুছে দেয় — ব্যক্তি, লেনদেন, আয়-ব্যয়,
  /// প্রোডাক্ট, ছবি, রিমাইন্ডার। সার্ভারের কপি আলাদা করে মুছতে হয়
  /// ([SyncService]), নইলে পরের সিঙ্কে ফিরে আসবে না কিন্তু সার্ভারে থেকে যাবে।
  Future<void> wipeAll() => _exclusive(() async {
    for (final c in all) {
      await Notifier.cancel(c.id);
    }
    final photos = await _db.query(
      'customers',
      columns: ['photo'],
      where: "photo != ''",
    );
    await _db.transaction((txn) async {
      for (final t in _allTables) {
        await txn.delete(t);
      }
    });
    for (final r in photos) {
      await deletePhoto(r['photo'] as String);
    }
    await refresh();
    await refreshProducts();
    logsChanged.value++;
  });

  /// এক্সপোর্টের জন্য মোছা হয়নি এমন সব রো, টেবিল ধরে। লেনদেনে ব্যক্তির নাম
  /// (`customer_name`) জুড়ে দেওয়া থাকে।
  Future<Map<String, List<Map<String, Object?>>>> exportRows() async => {
    'entries': await _db.rawQuery('''
      SELECT e.*, c.name AS customer_name, c.phone AS customer_phone
      FROM entries e JOIN customers c ON c.id = e.customer_id
      WHERE e.deleted = 0 AND c.deleted = 0
      ORDER BY e.date
    '''),
    'sales': await _db.rawQuery('''
      SELECT s.*, c.name AS customer_name
      FROM sales s LEFT JOIN customers c ON c.id = s.customer_id
      WHERE s.deleted = 0
      ORDER BY s.date
    '''),
    'purchases': await _db.rawQuery('''
      SELECT pu.*, p.name AS product_name
      FROM purchases pu LEFT JOIN products p ON p.id = pu.product_id
      WHERE pu.deleted = 0
      ORDER BY pu.date
    '''),
    'expenses': await _db.query(
      'expenses',
      where: 'deleted = 0',
      orderBy: 'date',
    ),
    'products': await _db.query(
      'products',
      where: 'deleted = 0',
      orderBy: 'name',
    ),
  };
}
