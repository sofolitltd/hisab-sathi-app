import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/entries/widgets/note_field.dart';
import 'package:hisab_sathi/features/purchase_sale/widgets/expense_category_field.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/features/purchase_sale/widgets/due_entry_fields.dart';

/// আগের ব্যয়/আয়ের বিস্তারিত — ক্যাটেগরি/টাকা/নোট/তারিখ এডিট বা পুরোটা মোছা।
Future<void> showExpenseDetailSheet(BuildContext context, Expense expense) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ExpenseDetailSheet(expense: expense),
    );

class _ExpenseDetailSheet extends StatefulWidget {
  const _ExpenseDetailSheet({required this.expense});
  final Expense expense;

  @override
  State<_ExpenseDetailSheet> createState() => _ExpenseDetailSheetState();
}

class _ExpenseDetailSheetState extends State<_ExpenseDetailSheet> {
  late final _category = TextEditingController(text: widget.expense.category);
  late final _amount = TextEditingController(text: _fmt(widget.expense.amount));
  late final _note = TextEditingController(text: widget.expense.note);
  late var _date = widget.expense.date;
  List<String> _recent = [];
  bool _saving = false;

  /// এই আয়/ব্যয়ের আগের বাকি (থাকলে) খুলেই দেখানো হয়।
  final _due = DueEntry();

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadDue();
  }

  Future<void> _loadDue() async {
    final d = (await Store.instance.expenseDues())[widget.expense.uid];
    final c = d == null ? null : Store.instance.byId(d.customerId);
    if (!mounted || d == null || c == null) return;
    _due
      ..toggle(true)
      ..pick(c);
    _due.paid.text = _fmt(widget.expense.amount - d.due);
  }

  bool get _income => widget.expense.isIncome;
  String get _word => _income ? 'আয়' : 'ব্যয়';
  Color get _color => _income ? saleColor : expenseColor;

  Future<void> _loadCategories() async {
    final list = await Store.instance.expenseCategories(income: _income);
    if (mounted) setState(() => _recent = list);
  }

  @override
  void dispose() {
    for (final c in [_category, _amount, _note]) {
      c.dispose();
    }
    _due.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      helpText: '$_wordের তারিখ',
    );
    if (d == null) return;
    setState(
      () => _date = DateUtils.isSameDay(d, DateTime.now()) ? DateTime.now() : d,
    );
  }

  Future<void> _save() async {
    final category = _category.text.trim();
    final amount = parseAmount(_amount.text);
    if (category.isEmpty) return toast(context, 'ক্যাটেগরি বাছুন');
    if (amount == null || amount <= 0) {
      return toast(context, 'সঠিক টাকার অঙ্ক লিখুন');
    }

    final due = _due.dueOf(amount);
    if (due > 0.009 && !_due.hasPerson) {
      return toast(
        context,
        _income ? 'কার কাছে পাবেন, লিখুন' : 'কার কাছে বাকি, লিখুন',
      );
    }

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    await Store.instance.updateExpense(
      widget.expense,
      category: category,
      amount: amount,
      date: _date,
      note: _note.text,
      customerId: due > 0.009 ? await _due.resolveCustomerId() : null,
      due: due,
    );
    if (!mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$_word আপডেট হয়েছে')));
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('এই $_word মুছবেন?'),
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
    if (ok != true || !mounted) return;
    await Store.instance.deleteExpense(widget.expense);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          Space.xl,
          Space.lg,
          Space.xl,
          Space.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$_word এডিট',
                    style: const TextStyle(
                      fontSize: FontSize.title,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'মুছুন',
                  icon: const Icon(AppIcons.delete),
                  onPressed: _delete,
                ),
                IconButton(
                  tooltip: 'বন্ধ করুন',
                  icon: const Icon(AppIcons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: Space.md),
            ExpenseCategoryField(
              controller: _category,
              recent: _recent,
              income: _income,
            ),
            const SizedBox(height: Space.sm),
            TextField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: amountTextStyle(_color),
              decoration: InputDecoration(
                hintText: 'টাকার অঙ্ক',
                prefixIcon: const Icon(AppIcons.amount),
              ),
            ),
            const SizedBox(height: Space.sm),
            NoteField(controller: _note, hint: 'নোট (ঐচ্ছিক)'),
            ListenableBuilder(
              listenable: _amount,
              builder: (context, _) => DueEntryFields(
                due: _due,
                total: parseAmount(_amount.text) ?? 0,
                income: _income,
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppIcons.date),
              title: Text(
                DateUtils.isSameDay(_date, DateTime.now())
                    ? 'আজ, ${fmtDateDMY(_date)}'
                    : fmtDateDMY(_date),
              ),
              trailing: const Text('বদলান'),
              onTap: _pickDate,
            ),
            const SizedBox(height: Space.sm),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: _color),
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
