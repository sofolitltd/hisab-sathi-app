import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/purchase_sale/product_form_sheet.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// প্রোডাক্ট লিস্ট থেকে বাছাই — না থাকলে এখান থেকেই নতুন বানানো যায়।
Future<Product?> pickProduct(BuildContext context) =>
    showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const _ProductPicker(),
    );

class _ProductPicker extends StatefulWidget {
  const _ProductPicker();

  @override
  State<_ProductPicker> createState() => _ProductPickerState();
}

class _ProductPickerState extends State<_ProductPicker> {
  final _store = Store.instance;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Product> _visible() {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return _store.products;
    return _store.products
        .where((p) => p.name.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _addNew() async {
    final id = await showProductForm(context);
    if (id != null && mounted) {
      Navigator.pop(context, _store.productById(id));
    }
  }

  Future<void> _edit(Product p) async {
    await showProductForm(context, product: p);
    if (mounted) setState(() {});
  }

  Future<void> _confirmDelete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('"${p.name}" মুছবেন?'),
        content: const Text(
          'এই প্রোডাক্টের পুরনো আয়/ব্যয়ের ইতিহাস থেকে যাবে।',
        ),
        actions: [
          DialogButtons(
            children: [
              FilledButton(
                style: dangerButtonStyle(ctx),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('মুছুন'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('বাতিল'),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok == true) {
      await _store.deleteProduct(p);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _visible();
    return DraggableScrollableSheet(
      initialChildSize: .7,
      minChildSize: .4,
      maxChildSize: .9,
      expand: false,
      builder: (context, scrollController) => Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.lg,
          Space.xs,
          Space.lg,
          Space.lg,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'প্রোডাক্ট বাছুন',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addNew,
                  icon: const Icon(AppIcons.add),
                  label: const Text('নতুন'),
                ),
              ],
            ),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'প্রোডাক্ট খুঁজুন',
                prefixIcon: Icon(AppIcons.search),
              ),
            ),
            const SizedBox(height: Space.sm),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('কোনো প্রোডাক্ট নেই'))
                  : ListView.builder(
                      controller: scrollController,
                      itemCount: list.length,
                      itemBuilder: (context, i) {
                        final p = list[i];
                        return ListTile(
                          leading: const Icon(AppIcons.product),
                          title: Text(p.name),
                          subtitle: Text(
                            'কেনা ${taka(p.buyPrice)} · বিক্রি ${taka(p.sellPrice)}',
                          ),
                          onTap: () => Navigator.pop(context, p),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'এডিট',
                                icon: const Icon(AppIcons.edit),
                                onPressed: () => _edit(p),
                              ),
                              IconButton(
                                tooltip: 'মুছুন',
                                icon: const Icon(AppIcons.delete),
                                onPressed: () => _confirmDelete(p),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
