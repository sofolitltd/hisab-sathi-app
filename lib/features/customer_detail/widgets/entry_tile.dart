import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class EntryTile extends StatelessWidget {
  const EntryTile({
    super.key,
    required this.entry,
    required this.text,
    required this.onTap,
  });
  final Entry entry;
  final LedgerText text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final isBaki = e.type == EntryType.baki;
    final color = isBaki ? bakiColor : jomaColor;
    return ListTile(
      onTap: onTap,
      onLongPress: onTap,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: .12),
        child: Icon(
          isBaki ? AppIcons.gave : AppIcons.got,
          color: color,
          size: 20,
        ),
      ),
      title: Text(e.note.isNotEmpty ? e.note : entryWord(e.type)),
      subtitle: Text(fmtDate(e.date)),
      trailing: Text(
        '${isBaki ? '+' : '−'} ${taka(e.amount)}',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: FontSize.body,
        ),
      ),
    );
  }
}
