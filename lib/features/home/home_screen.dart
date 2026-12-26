import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/dashboard/widgets/recent_tile.dart';
import 'package:hisab_sathi/features/home/quick_add.dart';
import 'package:hisab_sathi/features/home/widgets/home_cards.dart';
import 'package:hisab_sathi/features/home/widgets/khata_card.dart';
import 'package:hisab_sathi/features/home/widgets/ledger_khata_card.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/features/home/widgets/top_bar.dart';
import 'package:hisab_sathi/features/stats/daily_report_screen.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/features/sync/sync_service.dart';

/// হোম ট্যাব — এক নজরে পুরো ব্যবসা: দেনা-পাওনা ও আজকের আয়-ব্যয় এক কার্ডে, আজকের
/// করণীয় আর সাম্প্রতিক লেনদেন। নিজে কোনো হিসাব বদলায় না; শুধু দেখায় আর
/// বিদ্যমান স্ক্রিনে পাঠায়, তাই ডেটা/API-তে কিছু যোগ করতে হয়নি।
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onProfileTap,
    required this.onTab,
  });

  final VoidCallback onProfileTap;

  /// নিচের বারের ট্যাবে যাওয়ার জন্য।
  final ValueChanged<int> onTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _store = Store.instance;
  double _sales = 0, _profit = 0, _expense = 0, _purchase = 0, _income = 0;
  double _gotToday = 0, _gaveToday = 0;
  ({double inflow, double outflow}) _cash = (inflow: 0, outflow: 0);
  List<(Entry, String)> _recent = [];

  @override
  void initState() {
    super.initState();
    _store.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _store.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final from = today();
    final to = DateTime(from.year, from.month, from.day, 23, 59, 59, 999);
    final trade = await _store.profitBetween(from, to);
    final expense = await _store.expenseTotalBetween(from, to);
    final income = await _store.expenseTotalBetween(from, to, income: true);
    final ledger = await _store.totalsBetween(from, null, null, true);
    final recent = await _store.recentEntries(5);
    final cash = await _store.cashBetween(from, to);
    if (!mounted) return;
    setState(() {
      _sales = trade.sales;
      _profit = trade.profit;
      _purchase = trade.purchaseCost;
      _expense = expense;
      _income = income;
      _gotToday = ledger.joma;
      _gaveToday = ledger.baki;
      _recent = recent;
      _cash = cash;
    });
  }

  void _push(Widget page) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final shop = UserTypeService.instance.isShop;
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final due = _store.customers.where((c) => c.hasDue).toList();
        final overdue = due
            .where((c) => dueStatus(c.dueDate) == DueStatus.overdue)
            .toList();
        final dueToday = due
            .where((c) => dueStatus(c.dueDate) == DueStatus.today)
            .length;
        final net = (shop ? _profit : 0) + _income - _expense;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                TopBar(onProfileTap: widget.onProfileTap),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: SyncService.instance.pullToRefresh,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Space.lg,
                        Space.xs,
                        Space.lg,
                        Space.fabClearance,
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(
                            left: Space.xxs,
                            bottom: Space.md,
                          ),
                          child: Text(
                            fmtDate(DateTime.now()),
                            style: TextStyle(
                              color: cs.onSurfaceVariant,
                              fontSize: FontSize.small,
                            ),
                          ),
                        ),
                        // দুই খাতা, একই চেহারা — আয়-ব্যয় ট্যাব আর
                        // দেনা-পাওনা ট্যাবের ওপরেও হুবহু এই কার্ড।
                        KhataCard(
                          title: 'আজকের আয়-ব্যয়',
                          onOpen: () => widget.onTab(_cashbookTab),
                          stats: [
                            KhataStat(
                              'আয়',
                              taka(shop ? _sales + _income : _income),
                              saleColor,
                            ),
                            KhataStat(
                              'ব্যয়',
                              taka((shop ? _purchase : 0) + _expense),
                              expenseColor,
                            ),
                            KhataStat(
                              shop
                                  ? (net < 0 ? 'নিট লোকসান' : 'নিট লাভ')
                                  : (net < 0 ? 'ঘাটতি' : 'হাতে থাকল'),
                              taka(net),
                              net < 0 ? bakiColor : cs.primary,
                              onTap: () =>
                                  _push(DailyReportScreen(date: today())),
                            ),
                          ],
                          // আয়-ব্যয় + দেনা-পাওনা মিলিয়ে আজকের আসল নগদ।
                          note:
                              'আজ হাতে এলো ${taka(_cash.inflow)} · গেলো ${taka(_cash.outflow)}',
                          actions: shop
                              ? const [QuickAdd.sale, QuickAdd.expense]
                              : const [QuickAdd.income, QuickAdd.expense],
                        ),
                        const SizedBox(height: Space.lg),
                        LedgerKhataCard(
                          gotToday: _gotToday,
                          gaveToday: _gaveToday,
                          onOpen: () => widget.onTab(_ledgerTab),
                        ),
                        if (overdue.isNotEmpty || dueToday > 0) ...[
                          const SizedBox(height: Space.x2l),
                          const HomeSectionTitle('আজ করণীয়'),
                          const SizedBox(height: Space.sm),
                          AttentionCard(
                            text: [
                              if (dueToday > 0)
                                'আজ মেয়াদ ${bn(dueToday)} জনের',
                              if (overdue.isNotEmpty)
                                'মেয়াদ পার ${bn(overdue.length)} জন',
                            ].join(' • '),
                            onTap: () => widget.onTab(_ledgerTab),
                          ),
                        ],
                        if (_recent.isNotEmpty) ...[
                          const SizedBox(height: Space.x2l),
                          HomeSectionTitle(
                            'সাম্প্রতিক লেনদেন',
                            action: 'সব দেখুন',
                            onAction: () => widget.onTab(_ledgerTab),
                          ),
                          const SizedBox(height: Space.sm),
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                                for (var i = 0; i < _recent.length; i++) ...[
                                  if (i > 0)
                                    Divider(
                                      height: 1,
                                      indent: 68,
                                      color: cs.outlineVariant.withValues(
                                        alpha: .5,
                                      ),
                                    ),
                                  RecentTile(
                                    entry: _recent[i].$1,
                                    name: _recent[i].$2,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

const _cashbookTab = 1;
const _ledgerTab = 2;
