import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// নতুন প্রোডাক্ট বা আগেরটা এডিট — নাম, কেনা দাম, বিক্রি দাম। [initialName] দিলে
/// (শুধু নতুন তৈরির সময়) নামের ঘর আগে থেকেই ভরা থাকে — যেমন বিক্রয়ে ফ্রি-টেক্সট
/// লেখা নাম সরাসরি প্রোডাক্ট লিস্টে যুক্ত করার সময়।
/// নতুন হলে id ফেরত দেয়, বাতিল করলে null।
Future<int?> showProductForm(
  BuildContext context, {
  Product? product,
  String initialName = '',
}) => showModalBottomSheet<int>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _ProductFormSheet(product: product, initialName: initialName),
);

class _ProductFormSheet extends StatefulWidget {
  const _ProductFormSheet({this.product, this.initialName = ''});
  final Product? product;
  final String initialName;

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  late final _name = TextEditingController(
    text: widget.product?.name ?? widget.initialName,
  );
  late final _buy = TextEditingController(
    text: widget.product == null ? '' : _fmt(widget.product!.buyPrice),
  );
  late final _sell = TextEditingController(
    text: widget.product == null ? '' : _fmt(widget.product!.sellPrice),
  );
  late var _unit = widget.product?.unit ?? ProductUnit.piece;
  bool _saving = false;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void dispose() {
    for (final c in [_name, _buy, _sell]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final buy = parseAmount(_buy.text) ?? 0;
    final sell = parseAmount(_sell.text) ?? 0;
    if (name.isEmpty) return toast(context, 'প্রোডাক্টের নাম লিখুন');

    setState(() => _saving = true);
    final store = Store.instance;
    int id;
    if (widget.product == null) {
      id = await store.addProduct(
        name: name,
        buyPrice: buy,
        sellPrice: sell,
        unit: _unit,
      );
    } else {
      id = widget.product!.id;
      await store.updateProduct(
        widget.product!,
        name: name,
        buyPrice: buy,
        sellPrice: sell,
        unit: _unit,
      );
    }
    if (mounted) Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.product != null;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.xl,
          Space.xs,
          Space.xl,
          Space.x3l,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    editing ? 'প্রোডাক্ট এডিট' : 'নতুন প্রোডাক্ট',
                    style: const TextStyle(
                      fontSize: FontSize.title,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'বন্ধ করুন',
                  icon: const Icon(AppIcons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
            TextField(
              controller: _name,
              autofocus: !editing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'প্রোডাক্টের নাম',
                prefixIcon: Icon(AppIcons.product),
              ),
            ),
            const SizedBox(height: Space.md),
            SegmentedButton<ProductUnit>(
              segments: const [
                ButtonSegment(
                  value: ProductUnit.piece,
                  label: Text('পিস (সংখ্যা ধরে)'),
                  icon: Icon(AppIcons.product),
                ),
                ButtonSegment(
                  value: ProductUnit.amount,
                  label: Text('টাকা (amount ধরে)'),
                  icon: Icon(AppIcons.price),
                ),
              ],
              selected: {_unit},
              onSelectionChanged: (s) => setState(() => _unit = s.first),
            ),
            const SizedBox(height: Space.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _buy,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      hintText: 'কেনা দাম',
                      prefixIcon: const Icon(AppIcons.amount),
                    ),
                  ),
                ),
                const SizedBox(width: Space.md),
                Expanded(
                  child: TextField(
                    controller: _sell,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      hintText: 'বিক্রি দাম',
                      prefixIcon: const Icon(AppIcons.amount),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: reportColor),
              onPressed: _saving ? null : _save,
              icon: const Icon(AppIcons.check),
              label: const Text('সেভ করুন'),
            ),
          ],
        ),
      ),
    );
  }
}
