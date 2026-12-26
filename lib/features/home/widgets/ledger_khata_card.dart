import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/voice/voice.dart';
import 'package:hisab_sathi/features/customers/customer_filters.dart';
import 'package:hisab_sathi/features/customers/people_list_page.dart';
import 'package:hisab_sathi/features/home/quick_add.dart';
import 'package:hisab_sathi/features/home/widgets/khata_card.dart';

/// দেনা-পাওনার খাতা কার্ড — হোম আর দেনা-পাওনা ট্যাবে হুবহু এটাই, যাতে দুই
/// জায়গায় একই সংখ্যা, একই বাটন। মোট পাওনা/দেনায় চাপলে সেই মানুষদের তালিকা।
class LedgerKhataCard extends StatelessWidget {
  const LedgerKhataCard({
    super.key,
    required this.gotToday,
    required this.gaveToday,
    this.onOpen,
    this.title = 'দেনা-পাওনা',
  });

  final double gotToday, gaveToday;

  /// হোমে "দেনা-পাওনা"; ট্যাবের ভেতরে (শিরোনামে আগেই লেখা) "সব মিলিয়ে"।
  final String title;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final store = Store.instance;
    final pabo = store.totalOf(Ledger.pabo);
    final debo = store.totalOf(Ledger.debo);
    final (overduePabo, overdueDebo) = paboDebo(
      store.customers.where(
        (c) => c.hasDue && dueStatus(c.dueDate) == DueStatus.overdue,
      ),
    );
    final late = overduePabo + overdueDebo >= .01;
    return KhataCard(
      title: title,
      onOpen: onOpen,
      onSpeak: () => Voice.instance.say(
        context,
        summarySpeech(
          pabo: pabo,
          debo: debo,
          overduePabo: overduePabo,
          overdueDebo: overdueDebo,
          gotToday: gotToday,
          gaveToday: gaveToday,
        ),
      ),
      stats: [
        KhataStat(
          'মোট পাওনা',
          taka(pabo),
          jomaColor,
          onTap: () =>
              openPeopleList(context, title: 'মোট পাওনা', ledger: Ledger.pabo),
        ),
        KhataStat(
          'মোট দেনা',
          taka(debo),
          bakiColor,
          onTap: () =>
              openPeopleList(context, title: 'মোট দেনা', ledger: Ledger.debo),
        ),
      ],
      note: late
          ? 'মেয়াদ পার — পাওনা ${taka(overduePabo)}, দেনা ${taka(overdueDebo)}'
          : 'আজ পেলাম ${taka(gotToday)} · দিলাম ${taka(gaveToday)}',
      noteColor: late ? bakiColor : null,
      actions: const [QuickAdd.got, QuickAdd.gave],
    );
  }
}
