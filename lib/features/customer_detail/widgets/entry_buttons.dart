import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// নিচের দুই বোতাম — হিসাব বাড়ানো (বাকি) ও কমানো (জমা)।
class EntryButtons extends StatelessWidget {
  const EntryButtons({super.key, required this.text, required this.onAdd});
  final LedgerText text;
  final ValueChanged<EntryType> onAdd;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.sm,
          Space.lg,
          Space.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: bakiColor),
                onPressed: () => onAdd(EntryType.baki),
                icon: const Icon(AppIcons.gave),
                label: Text(text.add),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: jomaColor),
                onPressed: () => onAdd(EntryType.joma),
                icon: const Icon(AppIcons.got),
                label: Text(text.reduce),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
