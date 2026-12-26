import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/purchase_sale/widgets/total_card.dart';
import 'package:hisab_sathi/features/stats/widgets/period_range.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// রাতের রিক্যাপ/সারাংশ নোটিফিকেশনে ট্যাপ করলে খোলে — পাওনা-দেনা আর
/// বিক্রয়-ক্রয়-ব্যয়ের হিসাব একসাথে। বাকি সব রিপোর্ট পেজের মতোই উপরে
/// সময়ভিত্তিক ফিল্টার (আজ/৭ দিন/মাস/বছর/সব সময়, তীরে আগে-পিছে)।
class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key, required this.date});
  final DateTime date;

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen>
    with PeriodRange {
  final _store = Store.instance;
  Map<Ledger, ({double baki, double joma, int count})>? _ledgerTotals;
  ({double sales, double profit, double purchaseCost})? _trade;
  double? _expense;
  double _income = 0;

  @override
  void initState() {
    super.initState();
    anchor = DateUtils.dateOnly(widget.date);
    onLoad();
  }

  @override
  void onLoad() {
    final (from, to) = range();
    () async {
      final ledgerTotals = {
        for (final l in Ledger.values)
          l: await _store.totalsBetween(from, to, l),
      };
      final trade = await _store.profitBetween(from, to);
      final expense = await _store.expenseTotalBetween(from, to);
      final income = await _store.expenseTotalBetween(from, to, income: true);
      if (!mounted) return;
      setState(() {
        _ledgerTotals = ledgerTotals;
        _trade = trade;
        _expense = expense;
        _income = income;
      });
    }();
  }

  @override
  Widget build(BuildContext context) {
    final ledgerTotals = _ledgerTotals;
    final trade = _trade;
    final expense = _expense;
    final shop = UserTypeService.instance.isShop;
    return Scaffold(
      appBar: AppBar(title: const Text('দৈনিক রিপোর্ট')),
      body: RefreshIndicator(
        onRefresh: () async => onLoad(),
        child: ListView(
          padding: const EdgeInsets.all(Space.lg),
          children: [
            buildFilter(),
            const SizedBox(height: Space.md),
            if (ledgerTotals == null || trade == null || expense == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.x4l),
                child: AppLoading(),
              )
            else ...[
              const Text(
                'পাওনা-দেনার হিসাব',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: FontSize.body,
                ),
              ),
              const SizedBox(height: Space.sm),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(Space.lg),
                  child: Builder(
                    builder: (context) {
                      final lines = <String>[
                        for (final l in Ledger.values)
                          if (ledgerTotals[l]!.count > 0)
                            '${LedgerText.of(l).name}: ${LedgerText.of(l).added} '
                                '${taka(ledgerTotals[l]!.baki)}, ${LedgerText.of(l).reduced} '
                                '${taka(ledgerTotals[l]!.joma)} (${bn(ledgerTotals[l]!.count)}টি)',
                      ];
                      return lines.isEmpty
                          ? const Text('এই সময়ে কোনো হিসাব লেখা হয়নি।')
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final l in lines)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: Space.xs,
                                    ),
                                    child: Text(l),
                                  ),
                              ],
                            );
                    },
                  ),
                ),
              ),
              const SizedBox(height: Space.xl),
              Text(
                shop ? 'ব্যবসার সারাংশ' : 'আয়-ব্যয়ের সারাংশ',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: FontSize.body,
                ),
              ),
              const SizedBox(height: Space.sm),
              if (!shop)
                Row(
                  children: [
                    Expanded(
                      child: TotalCard(
                        label: 'আয়',
                        value: taka(_income),
                        color: saleColor,
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: TotalCard(
                        label: 'ব্যয়',
                        value: taka(expense),
                        color: expenseColor,
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: TotalCard(
                        label: _income - expense < 0 ? 'ঘাটতি' : 'হাতে থাকল',
                        value: taka((_income - expense).abs()),
                        color: _income - expense < 0
                            ? expenseColor
                            : Colors.green,
                      ),
                    ),
                  ],
                )
              else ...[
                if (_income >= 0.01) ...[
                  TotalCard(
                    label: 'অন্যান্য আয়',
                    value: taka(_income),
                    color: saleColor,
                  ),
                  const SizedBox(height: Space.sm),
                ],
                Row(
                  children: [
                    Expanded(
                      child: TotalCard(
                        label: 'বিক্রয়',
                        value: taka(trade.sales),
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: TotalCard(
                        label: 'ক্রয়',
                        value: taka(trade.purchaseCost),
                        color: expenseColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    Expanded(
                      child: TotalCard(
                        label: 'ব্যয়',
                        value: taka(expense),
                        color: expenseColor,
                      ),
                    ),
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: TotalCard(
                        label: 'লাভ',
                        value: taka(trade.profit + _income - expense),
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
