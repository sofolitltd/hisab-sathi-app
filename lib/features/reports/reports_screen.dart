import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/home/quick_add.dart';
import 'package:hisab_sathi/features/purchase_sale/expense_history_screen.dart';
import 'package:hisab_sathi/features/purchase_sale/report_screen.dart';
import 'package:hisab_sathi/features/purchase_sale/sale_history_screen.dart';
import 'package:hisab_sathi/features/stats/daily_report_screen.dart';
import 'package:hisab_sathi/features/stats/stats_screen.dart';

/// রিপোর্ট ট্যাব — আগে হোম, প্রোফাইল আর আয়/ব্যয় পাতার কোণায় ছড়ানো ছিল,
/// এখন সব রিপোর্ট আর লেনদেনের তালিকা এক জায়গায়, প্রতিটার একটাই নাম।
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: UserTypeService.instance,
      builder: (context, _) {
        final shop = UserTypeService.instance.isShop;
        return Scaffold(
          appBar: AppBar(title: const Text('রিপোর্ট')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.page,
              Space.sm,
              Space.page,
              Space.fabClearance,
            ),
            children: [
              _TodayHero(shop: shop),
              const SizedBox(height: Space.x2l),
              SectionCard(
                title: 'হিসাবের রিপোর্ট',
                children: [
                  _ReportTile(
                    icon: AppIcons.report,
                    color: reportColor,
                    shape: MaterialShapes.gem,
                    title: 'আয়-ব্যয় রিপোর্ট',
                    subtitle: shop
                        ? 'বিক্রয়, লাভ-ক্ষতি, ক্যাটেগরি আর প্রোডাক্ট'
                        : 'আয়, ব্যয় আর ক্যাটেগরি ধরে',
                    page: () => const IncomeExpenseReportScreen(),
                  ),
                  _ReportTile(
                    icon: AppIcons.chart,
                    color: cs.primary,
                    shape: MaterialShapes.cookie4Sided,
                    title: 'দেনা-পাওনার রিপোর্ট',
                    subtitle: 'কার কাছে কত, মাসের হিসাব, মেয়াদ পার',
                    page: () => const StatsScreen(),
                  ),
                ],
              ),
              const SizedBox(height: Space.x2l),
              SectionCard(
                title: 'সব লেনদেন',
                children: [
                  if (shop)
                    _ReportTile(
                      icon: QuickAdd.sale.icon,
                      color: QuickAdd.sale.color(cs),
                      shape: QuickAdd.sale.shape,
                      title: 'বিক্রয়ের তালিকা',
                      subtitle: 'প্রতিটা বিক্রয়, বাকি আর লাভ',
                      page: () => const SaleHistoryScreen(),
                    ),
                  _ReportTile(
                    icon: QuickAdd.income.icon,
                    color: QuickAdd.income.color(cs),
                    shape: QuickAdd.income.shape,
                    title: '${QuickAdd.income.label}ের তালিকা',
                    subtitle: QuickAdd.income.hint,
                    page: () => const ExpenseHistoryScreen(income: true),
                  ),
                  _ReportTile(
                    icon: QuickAdd.expense.icon,
                    color: QuickAdd.expense.color(cs),
                    shape: QuickAdd.expense.shape,
                    title: 'ব্যয়ের তালিকা',
                    subtitle: QuickAdd.expense.hint,
                    page: () => const ExpenseHistoryScreen(),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// ওপরের বড় কার্ড — সবচেয়ে বেশি দেখা রিপোর্ট, আজকের দিনের।
class _TodayHero extends StatelessWidget {
  const _TodayHero({required this.shop});
  final bool shop;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => DailyReportScreen(date: today())),
        ),
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Row(
            children: [
              ShapedIcon(
                icon: AppIcons.dailyReport,
                color: cs.onPrimaryContainer,
                shape: MaterialShapes.sunny,
                size: 64,
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'আজকের রিপোর্ট',
                      style: TextStyle(
                        fontSize: FontSize.title,
                        fontWeight: FontWeight.w700,
                        color: cs.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(
                      shop
                          ? 'দেনা-পাওনা, বিক্রয়, ক্রয় ও ব্যয় — দিন ধরে'
                          : 'দেনা-পাওনা, আয় ও ব্যয় — দিন ধরে',
                      style: TextStyle(
                        fontSize: FontSize.small,
                        color: cs.onPrimaryContainer.withValues(alpha: .8),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(AppIcons.chevronRight, color: cs.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({
    required this.icon,
    required this.color,
    required this.shape,
    required this.title,
    required this.subtitle,
    required this.page,
  });

  final IconData icon;
  final Color color;
  final RoundedPolygon shape;
  final String title, subtitle;
  final Widget Function() page;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: ShapedIcon(icon: icon, color: color, shape: shape, size: 44),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(AppIcons.chevronRight),
    onTap: () =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page())),
  );
}
