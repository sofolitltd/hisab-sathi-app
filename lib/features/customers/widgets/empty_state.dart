import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class CustomersEmptyState extends StatelessWidget {
  const CustomersEmptyState({
    super.key,
    required this.isSearch,
    required this.noCustomers,
  });
  final bool isSearch, noCustomers;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (icon, title, sub) = isSearch
        ? (AppIcons.searchOff, 'কাউকে পাওয়া যায়নি', 'অন্য নাম দিয়ে খুঁজুন')
        : noCustomers
        ? (AppIcons.khata, 'খাতা এখনো খালি', LedgerText.pabo.emptyHint)
        : (AppIcons.allClear, 'এখানে কেউ নেই', 'এই তালিকায় কেউ নেই');
    return Padding(
      padding: const EdgeInsets.all(Space.x3l),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: cs.primary.withValues(alpha: .5)),
          const SizedBox(height: Space.md),
          Text(
            title,
            style: const TextStyle(
              fontSize: FontSize.bodyLarge,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Space.sm),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
