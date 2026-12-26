import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/customer_detail/customer_form.dart';
import 'package:hisab_sathi/features/customer_detail/customer_navigation.dart';
import 'package:hisab_sathi/features/entries/entry_sheet.dart';
import 'package:hisab_sathi/features/purchase_sale/purchase_screen.dart';
import 'package:hisab_sathi/features/purchase_sale/sale_screen.dart';

/// নতুন কিছু লেখার সব পথ এক জায়গায় — নিচের "নতুন" বাটন, হোমের দ্রুত বাটন,
/// সবাই এটাই ব্যবহার করে, তাই প্রতিটা কাজের নাম, আইকন, রঙ আর আকার অ্যাপ জুড়ে
/// এক থাকে।
enum QuickAdd {
  sale,
  income,
  expense,
  got,
  gave,
  person;

  String get label => switch (this) {
    sale => 'বিক্রয়',
    // দোকানে বিক্রয়ই মূল আয়, তাই বাকিটা "অন্য আয়"।
    income => UserTypeService.instance.isShop ? 'অন্য আয়' : 'আয়',
    expense => 'ব্যয়',
    got => 'পেলাম',
    gave => 'দিলাম',
    person => 'নতুন ব্যক্তি',
  };

  String get hint => switch (this) {
    sale => 'দোকানের বিক্রি',
    income =>
      UserTypeService.instance.isShop ? 'কমিশন, ভাড়া' : 'বেতন, হাত খরচ',
    expense => 'বাজার, বিল, ভাড়া',
    got => 'কারও কাছ থেকে',
    gave => 'কাউকে দিলাম',
    person => 'খাতায় নতুন নাম',
  };

  IconData get icon => switch (this) {
    sale => AppIcons.sale,
    income => AppIcons.income,
    expense => AppIcons.expense,
    got => AppIcons.got,
    gave => AppIcons.gave,
    person => AppIcons.personAdd,
  };

  Color color(ColorScheme cs) => switch (this) {
    sale || income => saleColor,
    expense => expenseColor,
    got => jomaColor,
    gave => bakiColor,
    person => cs.primary,
  };

  RoundedPolygon get shape => switch (this) {
    sale => MaterialShapes.cookie9Sided,
    income => MaterialShapes.clover4Leaf,
    expense => MaterialShapes.softBurst,
    got || gave => MaterialShapes.cookie4Sided,
    person => MaterialShapes.circle,
  };

  /// এই ব্যবহারকারীর জন্য কোনগুলো, কোন ক্রমে — বেশি লাগে এমনটা আগে।
  static List<QuickAdd> forUser() => UserTypeService.instance.isShop
      ? const [sale, expense, income, got, gave, person]
      : const [income, expense, got, gave, person];

  /// হোমের দ্রুত বাটনের সারি — চারটা মূল কাজ (পেলাম/দিলাম দুটোই রাখা)।
  static List<QuickAdd> forHome() => UserTypeService.instance.isShop
      ? const [sale, expense, got, gave]
      : const [income, expense, got, gave];

  Future<void> run(BuildContext context) async {
    void push(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    switch (this) {
      case sale:
        push(const SaleScreen());
      case income:
        push(const PurchaseScreen(income: true));
      case expense:
        push(const PurchaseScreen());
      case got:
        await showEntrySheet(context, type: EntryType.joma);
      case gave:
        await showEntrySheet(context, type: EntryType.baki);
      case person:
        final id = await showCustomerForm(context);
        if (id != null && context.mounted) openCustomer(context, id);
    }
  }
}

/// "নতুন" চাপলে নিচ থেকে ওঠা শিট — কী লিখবেন বেছে নিন।
Future<void> showQuickAddSheet(BuildContext context) async {
  HapticFeedback.selectionClick();
  final picked = await showModalBottomSheet<QuickAdd>(
    context: context,
    builder: (ctx) {
      final cs = Theme.of(ctx).colorScheme;
      final items = QuickAdd.forUser();
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            0,
            Space.page,
            Space.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: Space.xs,
                  bottom: Space.md,
                ),
                child: Text(
                  'কী লিখবেন?',
                  style: Theme.of(ctx).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: Space.xs,
                crossAxisSpacing: Space.xs,
                childAspectRatio: .92,
                children: [
                  for (final a in items)
                    ActionTile(
                      icon: a.icon,
                      label: a.label,
                      subtitle: a.hint,
                      color: a.color(cs),
                      shape: a.shape,
                      onTap: () => Navigator.pop(ctx, a),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  if (picked != null && context.mounted) await picked.run(context);
}
