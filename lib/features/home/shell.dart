import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/notifications/notifier.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/customer_detail/customer_navigation.dart';
import 'package:hisab_sathi/features/home/ledger_screen.dart';
import 'package:hisab_sathi/features/cashbook/cashbook_screen.dart';
import 'package:hisab_sathi/features/home/home_screen.dart';
import 'package:hisab_sathi/features/home/quick_add.dart';
import 'package:hisab_sathi/features/reports/reports_screen.dart';
import 'package:hisab_sathi/features/profile/profile_screen.dart';
import 'package:hisab_sathi/features/stats/daily_report_screen.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// নিচে চারটা ট্যাব — হোম, আয়-ব্যয়, দেনা-পাওনা, রিপোর্ট (M3 NavigationBar)।
/// আয়-ব্যয় আর দেনা-পাওনা ট্যাব একই গড়নের (খাতা কার্ড + তালিকা); প্রোফাইল
/// হোমের ওপরের ছবির বৃত্ত থেকে খোলে।
/// বিক্রয়/আয়/ব্যয়/দিলাম/পেলাম/নতুন ব্যক্তি আর আলাদা ট্যাব বা বাটনে ছড়ানো
/// নয়: ডানদিকের "নতুন" বাটন থেকে একটাই শিট ([showQuickAddSheet]), সেখান থেকে
/// পুরো পাতা বা শিট খোলে। দেনা-পাওনা ট্যাবে ড্যাশবোর্ড আর ব্যক্তি তালিকা
/// পিল-ট্যাবে একসাথে।
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _ledgerPill = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    Notifier.openCustomer.addListener(_openFromNotification);
    Notifier.openReport.addListener(_openReportFromNotification);
    Store.instance.guestRecords.addListener(_onGuestRecords);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _openFromNotification(),
    );
  }

  @override
  void dispose() {
    Notifier.openCustomer.removeListener(_openFromNotification);
    Notifier.openReport.removeListener(_openReportFromNotification);
    Store.instance.guestRecords.removeListener(_onGuestRecords);
    _ledgerPill.dispose();
    super.dispose();
  }

  void _onGuestRecords() => WidgetsBinding.instance
    ..addPostFrameCallback((_) => _askGuestImport())
    ..scheduleFrame();

  /// ওপরের পাতা (যেমন লগইন) বন্ধ হলেও ডাকা হয়, কারণ ModalRoute.of-এ নির্ভর করে।
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context)?.isCurrent ?? false) _onGuestRecords();
  }

  bool _askingGuest = false;

  /// লগইনের আগে লেখা হিসাব থাকলে এই অ্যাকাউন্টে আনবে কি না জিজ্ঞেস করে।
  /// লগইনের পাতা খোলা থাকতে নয় — সেটা বন্ধ হয়ে এই পাতা সামনে এলে।
  Future<void> _askGuestImport() async {
    final store = Store.instance;
    if (!mounted || _askingGuest || store.guestRecords.value == 0) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _askingGuest = true;
    final session = store.session;
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('আগের হিসাব আনবেন?'),
        content: Text(
          'লগইন করার আগে এই ফোনে ${bn(store.guestRecords.value)}টি হিসাব লেখা '
          'হয়েছিল। এগুলো কি এই অ্যাকাউন্টে যোগ করবেন? অন্য কেউ লিখে থাকলে '
          '"এখন না" চাপুন।',
        ),
        actions: [
          DialogButtons(
            children: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('যোগ করুন'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('এখন না'),
              ),
            ],
          ),
        ],
      ),
    );
    try {
      if (yes == true) {
        await store.importGuest(session);
        messenger.showSnackBar(
          const SnackBar(content: Text('আগের হিসাব যোগ হয়েছে')),
        );
      } else {
        await store.declineGuest();
      }
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('হিসাব আনা যায়নি। অ্যাপ আবার খুলে চেষ্টা করুন'),
        ),
      );
    } finally {
      _askingGuest = false;
    }
  }

  void _openFromNotification() {
    final id = Notifier.openCustomer.value;
    if (id == null || !mounted) return;
    Notifier.openCustomer.value = null;
    if (Store.instance.byId(id) != null) openCustomer(context, id);
  }

  void _openReportFromNotification() {
    final date = Notifier.openReport.value;
    if (date == null || !mounted) return;
    Notifier.openReport.value = null;
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => DailyReportScreen(date: date)));
  }

  /// প্রোফাইল এখন ট্যাব নয় — হোমের ওপরের ছবির বৃত্ত থেকে আলাদা পাতা।
  void _openProfile() =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProfileScreen()));

  void _goTab(int i) {
    if (i == _tab) return;
    HapticFeedback.selectionClick();
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        // বাইরের Scaffold কিবোর্ডের জায়গা আগেই ছেড়ে দেয়; ভেতরের ট্যাবের
        // Scaffold আবার ছাড়লে নিচের অংশ ফাঁকা হয়ে যায়।
        body: MediaQuery(
          data: MediaQuery.of(context).removeViewInsets(removeBottom: true),
          child: IndexedStack(
            index: _tab,
            children: [
              HomeScreen(onProfileTap: _openProfile, onTab: _goTab),
              const CashbookScreen(),
              LedgerScreen(pill: _ledgerPill),
              const ReportsScreen(),
            ],
          ),
        ),
        // নতুন কিছু লেখার একটাই পথ — যেকোনো ট্যাব থেকে একই শিট।
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'quick-add',
          onPressed: () => showQuickAddSheet(context),
          icon: const Icon(AppIcons.add),
          label: const Text('নতুন'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _goTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(AppIcons.navHome),
              selectedIcon: Icon(AppIcons.navHomeSelected),
              label: 'হোম',
            ),
            NavigationDestination(
              icon: Icon(AppIcons.navCashbook),
              selectedIcon: Icon(AppIcons.navCashbookSelected),
              label: 'আয়-ব্যয়',
            ),
            NavigationDestination(
              icon: Icon(AppIcons.navLedger),
              selectedIcon: Icon(AppIcons.navLedgerSelected),
              label: 'দেনা-পাওনা',
            ),
            NavigationDestination(
              icon: Icon(AppIcons.navReports),
              selectedIcon: Icon(AppIcons.navReportsSelected),
              label: 'রিপোর্ট',
            ),
          ],
        ),
      ),
    );
  }
}
