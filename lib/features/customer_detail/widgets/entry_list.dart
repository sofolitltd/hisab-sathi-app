import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/features/customer_detail/widgets/entry_tile.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// একজনের লেনদেনের তালিকা — লোড হচ্ছে, ফাঁকা, বা কার্ডে সাজানো এন্ট্রি।
class EntryList extends StatelessWidget {
  const EntryList({
    super.key,
    required this.entries,
    required this.text,
    required this.onTap,
  });

  /// null = এখনো লোড হচ্ছে।
  final List<Entry>? entries;
  final LedgerText text;
  final ValueChanged<Entry> onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final list = entries;
    if (list == null) {
      return const Padding(
        padding: EdgeInsets.all(Space.x2l),
        child: AppLoading(),
      );
    }
    if (list.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(Space.x2l),
        child: Center(
          child: Text(
            'এখনো কোনো লেনদেন নেই',
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 64),
                EntryTile(
                  entry: list[i],
                  text: text,
                  onTap: () => onTap(list[i]),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Text(
            'এডিট বা মুছতে এন্ট্রিতে চাপুন',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: FontSize.caption,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
