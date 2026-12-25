import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/features/customer_detail/customer_screen.dart';

/// কাস্টমার/পাওনাদারের পাতা খোলা।
void openCustomer(BuildContext context, int id) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => CustomerScreen(id: id)),
  );
}
