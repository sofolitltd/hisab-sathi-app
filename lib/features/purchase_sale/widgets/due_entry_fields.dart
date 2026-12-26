import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/entries/widgets/entry_name_field.dart';
import 'package:hisab_sathi/features/entries/widgets/picked_customer_chip.dart';

/// আয়/ব্যয়ের "বাকি" — পুরো টাকা দেওয়া/পাওয়া হয়নি, বাকিটা কার খাতায়।
/// ফর্মের বাইরে থাকে, যাতে নতুন লেখা আর এডিট দুই জায়গায় একই।
class DueEntry extends ChangeNotifier {
  DueEntry({Customer? customer, double? paid}) {
    if (customer != null) {
      on = true;
      this.customer = customer;
      typedName = customer.name;
      if (paid != null) this.paid.text = _fmt(paid);
    }
  }

  bool on = false;
  Customer? customer;
  String typedName = '';
  final paid = TextEditingController();

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  void toggle(bool v) {
    on = v;
    notifyListeners();
  }

  void pick(Customer c) {
    customer = c;
    typedName = c.name;
    notifyListeners();
  }

  void type(String t) {
    typedName = t;
    if (customer != null && customer!.name != t) customer = null;
    notifyListeners();
  }

  void clearCustomer() {
    customer = null;
    typedName = '';
    notifyListeners();
  }

  void reset() {
    on = false;
    customer = null;
    typedName = '';
    paid.clear();
    notifyListeners();
  }

  /// মোট [total] থেকে এখন দেওয়া/পাওয়া বাদ — খাতায় যাবে এটুকু।
  double dueOf(double total) {
    if (!on) return 0;
    final p = parseAmount(paid.text) ?? 0;
    return (total - p).clamp(0, double.infinity);
  }

  bool get hasPerson => customer != null || typedName.trim().isNotEmpty;

  /// সেভের সময় — বাছা মানুষ, নইলে হুবহু নামের পুরোনো জন, নইলে নতুন।
  Future<int?> resolveCustomerId() async {
    if (!on) return null;
    if (customer != null) return customer!.id;
    final typed = typedName.trim();
    if (typed.isEmpty) return null;
    final existing = Store.instance.customers
        .where((c) => c.name.trim().toLowerCase() == typed.toLowerCase())
        .firstOrNull;
    return existing?.id ?? Store.instance.addCustomer(name: typed);
  }

  @override
  void dispose() {
    paid.dispose();
    super.dispose();
  }
}

/// সুইচ + (চালু থাকলে) কার কাছে, এখন কত, আর বাকির এক লাইন।
class DueEntryFields extends StatelessWidget {
  const DueEntryFields({
    super.key,
    required this.due,
    required this.total,
    required this.income,
  });

  final DueEntry due;

  /// ফর্মের মোট টাকা (এখনকার লেখা থেকে)।
  final double total;
  final bool income;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([due, due.paid]),
      builder: (context, _) {
        final amount = due.dueOf(total);
        // ব্যয়ের বাকি = আমার দেনা; আয়ের বাকি = আমার পাওনা।
        final ledger = income ? Ledger.pabo : Ledger.debo;
        final name = due.customer?.name ?? due.typedName.trim();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: due.on,
              onChanged: due.toggle,
              secondary: const Icon(AppIcons.ledger),
              title: Text(income ? 'পুরো টাকা পাইনি' : 'পুরো টাকা দিইনি'),
              subtitle: const Text('বাকিটা দেনা-পাওনার খাতায় যাবে'),
            ),
            if (due.on) ...[
              const SizedBox(height: Space.xs),
              if (due.customer != null)
                PickedCustomerChip(
                  customer: due.customer!,
                  text: LedgerText.of(ledger),
                  onClear: due.clearCustomer,
                )
              else
                EntryNameField(
                  hint: income ? 'কার কাছে পাবো?' : 'কার কাছে বাকি?',
                  text: LedgerText.of(ledger),
                  autofocus: false,
                  onChanged: due.type,
                  onSelected: due.pick,
                ),
              const SizedBox(height: Space.md),
              TextField(
                controller: due.paid,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: amountTextStyle(income ? saleColor : expenseColor),
                decoration: InputDecoration(
                  hintText: income ? 'এখন কত পেলাম' : 'এখন কত দিলাম',
                  prefixIcon: const Icon(AppIcons.amount),
                ),
              ),
              if (total > 0) ...[
                const SizedBox(height: Space.sm),
                Text(
                  amount < .01
                      ? 'কোনো বাকি নেই'
                      : name.isEmpty
                      ? 'বাকি ${taka(amount)} — কার কাছে, লিখুন'
                      : 'বাকি ${taka(amount)} — $name-এর কাছে '
                            '${income ? 'পাওনা' : 'দেনা'} হবে',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: amount < .01
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : (income ? jomaColor : bakiColor),
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}
