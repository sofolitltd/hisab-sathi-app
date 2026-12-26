import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/features/customers/customer_filters.dart';
import 'package:hisab_sathi/features/customers/widgets/pabo_debo_total.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.title,
    this.customers = const [],
    this.side,
    this.onSide,
  });
  final String title;
  final List<Customer> customers;
  final Ledger? side;
  final ValueChanged<Ledger?>? onSide;

  @override
  Widget build(BuildContext context) {
    final (pabo, debo) = paboDebo(customers);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Space.sm,
      runSpacing: Space.sm,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: FontSize.bodyLarge,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (onSide != null)
          PaboDeboTotal(
            pabo: pabo,
            debo: debo,
            selected: side,
            onSelect: onSide!,
          ),
      ],
    );
  }
}
