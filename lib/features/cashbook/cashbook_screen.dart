import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/home/quick_add.dart';
import 'package:hisab_sathi/features/home/widgets/khata_card.dart';
import 'package:hisab_sathi/features/purchase_sale/expense_detail_sheet.dart';
import 'package:hisab_sathi/features/purchase_sale/sale_detail_sheet.dart';
import 'package:hisab_sathi/features/sync/sync_service.dart';

/// আয়-ব্যয় ট্যাব — দেনা-পাওনার মতোই: ওপরে খাতা কার্ড (এই মাসের আয়, ব্যয়,
/// হাতে থাকল + আয়/ব্যয় বাটন), নিচে দিন ধরে সাজানো সব লেনদেন। মাস বদলানো
/// যায় দুই পাশের তীরে। দোকান হলে বিক্রয়ও এখানেই, আয়ের সাথে।
class CashbookScreen extends StatefulWidget {
  const CashbookScreen({super.key});

  @override
  State<CashbookScreen> createState() => _CashbookScreenState();
}

/// তালিকার একটা সারি — বিক্রয়, সাধারণ আয় বা ব্যয়।
class _Item {
  _Item.sale(Sale this.sale)
    : expense = null,
      date = sale.date,
      amount = sale.receivedAmount,
      debt = null,
      kind = QuickAdd.sale;
  _Item.expense(Expense this.expense, [this.debt])
    : sale = null,
      date = expense.date,
      amount = expense.amount,
      kind = expense.isIncome ? QuickAdd.income : QuickAdd.expense;

  final Sale? sale;
  final Expense? expense;
  final DateTime date;
  final double amount;
  final QuickAdd kind;

  /// আয়/ব্যয়ের বাকি — কার খাতায়, কত (না থাকলে null)।
  final ({int customerId, double due})? debt;

  bool get incoming => kind != QuickAdd.expense;

  String get title {
    if (sale != null) {
      final name = sale!.productName.trim();
      return name.isEmpty ? 'বিক্রয়' : name;
    }
    return expense!.category;
  }

  String get subtitle {
    final time = fmtTimeAmPm(date.hour, date.minute);
    final note = (sale?.note ?? expense?.note ?? '').trim();
    final who = debt == null
        ? ''
        : Store.instance.byId(debt!.customerId)?.name ?? '';
    final due = sale != null && sale!.due >= .01
        ? 'বাকি ${taka(sale!.due)}'
        : debt != null
        ? 'বাকি ${taka(debt!.due)}${who.isEmpty ? '' : ' · $who'}'
        : '';
    return [
      time,
      if (due.isNotEmpty) due,
      if (note.isNotEmpty) note,
    ].join(' · ');
  }
}

class _CashbookScreenState extends State<CashbookScreen> {
  final _store = Store.instance;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  double _income = 0, _expense = 0, _net = 0;
  ({double inflow, double outflow}) _cash = (inflow: 0, outflow: 0);
  List<_Item> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _store.addListener(_load);
    UserTypeService.instance.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _store.removeListener(_load);
    UserTypeService.instance.removeListener(_load);
    super.dispose();
  }

  bool get _isThisMonth {
    final now = DateTime.now();
    return _month.year == now.year && _month.month == now.month;
  }

  Future<void> _load() async {
    final shop = UserTypeService.instance.isShop;
    final from = _month;
    final to = DateTime(
      _month.year,
      _month.month + 1,
    ).subtract(const Duration(milliseconds: 1));
    final incomes = await _store.expensesBetween(from, to, income: true);
    final expenses = await _store.expensesBetween(from, to);
    final sales = shop ? await _store.salesBetween(from, to) : <Sale>[];
    final trade = shop
        ? await _store.profitBetween(from, to)
        : (sales: 0.0, profit: 0.0, purchaseCost: 0.0);
    final dues = await _store.expenseDues();
    final cash = await _store.cashBetween(from, to);
    double sum(List<Expense> l) => l.fold(0, (s, e) => s + e.amount);
    final items = [
      ...sales.map(_Item.sale),
      for (final e in [...incomes, ...expenses]) _Item.expense(e, dues[e.uid]),
    ]..sort((a, b) => b.date.compareTo(a.date));
    if (!mounted) return;
    setState(() {
      // হোমের "আজ" কার্ডের মতোই হিসাব: দোকানে বিক্রয় + অন্য আয়, আর
      // ব্যয়ে মাল কেনার দামও।
      _income = trade.sales + sum(incomes);
      _expense = trade.purchaseCost + sum(expenses);
      _net = trade.profit + sum(incomes) - sum(expenses);
      _items = items;
      _cash = cash;
      _loading = false;
    });
  }

  void _shift(int months) {
    setState(() {
      _month = DateTime(_month.year, _month.month + months);
      _loading = true;
    });
    _load();
  }

  Future<void> _open(_Item i) async {
    if (i.sale != null) {
      await showSaleDetailSheet(context, i.sale!);
    } else {
      await showExpenseDetailSheet(context, i.expense!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shop = UserTypeService.instance.isShop;
    final days = <DateTime, List<_Item>>{};
    for (final i in _items) {
      days.putIfAbsent(DateUtils.dateOnly(i.date), () => []).add(i);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('আয়-ব্যয়')),
      body: RefreshIndicator(
        onRefresh: () async {
          await SyncService.instance.pullToRefresh();
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            0,
            Space.page,
            Space.fabClearance,
          ),
          children: [
            _MonthNav(month: _month, canNext: !_isThisMonth, onShift: _shift),
            const SizedBox(height: Space.sm),
            KhataCard(
              title: _isThisMonth ? 'এই মাস' : _monthLabel(_month),
              stats: [
                KhataStat('আয়', taka(_income), saleColor),
                KhataStat('ব্যয়', taka(_expense), expenseColor),
                KhataStat(
                  shop
                      ? (_net < 0 ? 'নিট লোকসান' : 'নিট লাভ')
                      : (_net < 0 ? 'ঘাটতি' : 'হাতে থাকল'),
                  taka(_net),
                  _net < 0 ? bakiColor : cs.primary,
                ),
              ],
              // দেনা-পাওনা মিলিয়ে আসল নগদ — বাকি রাখা অংশ বাদ।
              note:
                  'হাতে এলো ${taka(_cash.inflow)} · গেলো ${taka(_cash.outflow)}',
              actions: shop
                  ? const [QuickAdd.sale, QuickAdd.expense]
                  : const [QuickAdd.income, QuickAdd.expense],
            ),
            const SizedBox(height: Space.x2l),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: Space.x3l),
                child: AppLoading(),
              )
            else if (_items.isEmpty)
              _Empty(shop: shop)
            else
              for (final MapEntry(key: day, value: list) in days.entries) ...[
                _DayHeader(day: day, items: list),
                const SizedBox(height: Space.sm),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (final (n, i) in list.indexed) ...[
                        if (n > 0) const Divider(indent: 72),
                        _ItemTile(item: i, onTap: () => _open(i)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Space.x2l),
              ],
          ],
        ),
      ),
    );
  }
}

String _monthLabel(DateTime m) => bn(DateFormat('MMMM yyyy', 'bn').format(m));

class _MonthNav extends StatelessWidget {
  const _MonthNav({
    required this.month,
    required this.canNext,
    required this.onShift,
  });
  final DateTime month;
  final bool canNext;
  final ValueChanged<int> onShift;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: 'আগের মাস',
        onPressed: () => onShift(-1),
        icon: const Icon(AppIcons.chevronLeft),
      ),
      Expanded(
        child: Text(
          _monthLabel(month),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: FontSize.body,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      IconButton(
        tooltip: 'পরের মাস',
        onPressed: canNext ? () => onShift(1) : null,
        icon: const Icon(AppIcons.chevronRight),
      ),
    ],
  );
}

/// দিনের শিরোনাম — তারিখ, আর সেদিনের মোট আয়/ব্যয়।
class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.items});
  final DateTime day;
  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final inSum = items
        .where((i) => i.incoming)
        .fold(0.0, (s, i) => s + i.amount);
    final outSum = items
        .where((i) => !i.incoming)
        .fold(0.0, (s, i) => s + i.amount);
    final label = day == today()
        ? 'আজ'
        : day == today().subtract(const Duration(days: 1))
        ? 'গতকাল'
        : fmtDate(day);
    final small = TextStyle(
      fontSize: FontSize.small,
      color: cs.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: FontSize.body,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (inSum > 0)
            Text('+${taka(inSum)}', style: small.copyWith(color: saleColor)),
          if (inSum > 0 && outSum > 0) Text('  ·  ', style: small),
          if (outSum > 0)
            Text(
              '−${taka(outSum)}',
              style: small.copyWith(color: expenseColor),
            ),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.onTap});
  final _Item item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = item.kind.color(cs);
    return ListTile(
      onTap: onTap,
      shape: const RoundedRectangleBorder(),
      leading: ShapedIcon(
        icon: item.kind.icon,
        color: color,
        shape: item.kind.shape,
        size: 40,
      ),
      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        item.subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${item.incoming ? '+' : '−'}${taka(item.amount)}',
        style: TextStyle(
          fontSize: FontSize.body,
          fontWeight: FontWeight.w700,
          color: item.incoming ? saleColor : expenseColor,
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.shop});
  final bool shop;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: Space.x3l),
      child: Column(
        children: [
          ShapedIcon(
            icon: AppIcons.income,
            color: cs.primary,
            shape: MaterialShapes.clover4Leaf,
            size: 72,
          ),
          const SizedBox(height: Space.lg),
          const Text(
            'এই মাসে কোনো আয়-ব্যয় লেখা হয়নি',
            style: TextStyle(
              fontSize: FontSize.body,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            shop
                ? 'ওপরের "বিক্রয়" বা "ব্যয়" বাটনে চাপ দিন'
                : 'ওপরের "আয়" বা "ব্যয়" বাটনে চাপ দিন',
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
