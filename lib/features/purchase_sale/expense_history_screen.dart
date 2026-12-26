import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/purchase_sale/expense_detail_sheet.dart';
import 'package:hisab_sathi/features/purchase_sale/widgets/total_card.dart';
import 'package:hisab_sathi/features/stats/widgets/period_range.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// ব্যয়ের পুরো লিস্ট — উপরে সময়ভিত্তিক ফিল্টার (আজ/৭ দিন/মাস/বছর/সব সময়)।
/// এডিট/মোছার জন্য যেকোনো আইটেমে ট্যাপ করা যায়।
class ExpenseHistoryScreen extends StatefulWidget {
  const ExpenseHistoryScreen({super.key, this.income = false});

  /// true = সাধারণ আয়ের লিস্ট।
  final bool income;

  @override
  State<ExpenseHistoryScreen> createState() => _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends State<ExpenseHistoryScreen>
    with PeriodRange {
  List<Expense>? _list;
  double? _total;

  @override
  void initState() {
    super.initState();
    onLoad();
  }

  @override
  void onLoad() {
    final (from, to) = range();
    () async {
      final store = Store.instance;
      final list = await store.expensesBetween(from, to, income: widget.income);
      final total = await store.expenseTotalBetween(
        from,
        to,
        income: widget.income,
      );
      if (!mounted) return;
      setState(() {
        _list = list;
        _total = total;
      });
    }();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    final total = _total;
    final word = widget.income ? 'আয়' : 'ব্যয়';
    final color = widget.income ? saleColor : expenseColor;
    return Scaffold(
      appBar: AppBar(title: Text('$wordের বিস্তারিত')),
      body: RefreshIndicator(
        onRefresh: () async => onLoad(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.md,
            Space.lg,
            Space.x2l,
          ),
          children: [
            buildFilter(),
            const SizedBox(height: Space.md),
            if (list == null || total == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Space.x4l),
                child: AppLoading(),
              )
            else ...[
              TotalCard(label: 'মোট $word', value: taka(total), color: color),
              const SizedBox(height: Space.lg),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Space.x2l),
                  child: Center(child: Text('এই সময়ে কোনো $word যুক্ত হয়নি')),
                )
              else
                for (final e in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Space.sm),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: .12),
                          child: Icon(AppIcons.category, color: color),
                        ),
                        title: Text(
                          e.category,
                          style: const TextStyle(
                            fontSize: FontSize.bodyLarge,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          [
                            fmtDateDMY(e.date),
                            if (e.note.isNotEmpty) e.note,
                          ].join(' • '),
                        ),
                        trailing: Text(
                          taka(e.amount),
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        onTap: () async {
                          await showExpenseDetailSheet(context, e);
                          onLoad();
                        },
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}
