part of 'store.dart';

/// নগদ — "আজ হাতে কত এলো, কত গেলো"। আয়-ব্যয় আর দেনা-পাওনা মিলিয়ে, কিন্তু
/// একই টাকা দুবার না গুনে:
/// * বিক্রয়ে শুধু হাতে পাওয়া টাকা; বাকিটা খাতার পাওনা, নগদ নয়।
/// * আয়/ব্যয়ে শুধু হাতে পাওয়া/দেওয়া অংশ; বাকি রাখা অংশ খাতায়।
/// * খাতার পেলাম/দিলাম নগদ — শুধু বিক্রয়/আয়/ব্যয়ের বাকির এন্ট্রি বাদ
///   (`-due-` uid), কারণ সেগুলোতে হাতে কোনো টাকা আসেনি বা যায়নি।
extension StoreCash on Store {
  Future<({double inflow, double outflow})> cashBetween(
    DateTime from,
    DateTime to,
  ) async {
    final args = [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch];
    Future<double> one(String sql, [List<Object?>? a]) async =>
        ((await _db.rawQuery(sql, a ?? args)).first['v'] as num?)?.toDouble() ??
        0;

    final sales = await one(
      'SELECT COALESCE(SUM(received_amount), 0) AS v FROM sales '
      'WHERE deleted = 0 AND date >= ? AND date <= ?',
    );
    final purchases = await one(
      'SELECT COALESCE(SUM(unit_cost * quantity), 0) AS v FROM purchases '
      'WHERE deleted = 0 AND date >= ? AND date <= ?',
    );
    // আয়/ব্যয়ের মোট থেকে তার খাতায় যাওয়া বাকি বাদ = হাতে আসা/যাওয়া।
    Future<double> paid(String kind) async =>
        await one(
          'SELECT COALESCE(SUM(amount), 0) AS v FROM expenses '
          'WHERE deleted = 0 AND kind = ? AND date >= ? AND date <= ?',
          [kind, ...args],
        ) -
        await one(
          "SELECT COALESCE(SUM(e.amount), 0) AS v FROM entries e "
          "JOIN expenses x ON e.uid LIKE x.uid || '-due-%' "
          'WHERE e.deleted = 0 AND x.deleted = 0 AND x.kind = ? '
          'AND x.date >= ? AND x.date <= ?',
          [kind, ...args],
        );
    Future<double> ledger(EntryType t) => one(
      "SELECT COALESCE(SUM(amount), 0) AS v FROM entries "
      "WHERE deleted = 0 AND type = ? AND uid NOT LIKE '%-due-%' "
      'AND date >= ? AND date <= ?',
      [t.name, ...args],
    );

    return (
      inflow: sales + await paid('income') + await ledger(EntryType.joma),
      outflow: purchases + await paid('expense') + await ledger(EntryType.baki),
    );
  }
}
