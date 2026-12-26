import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/voice/voice.dart';
import 'package:hisab_sathi/core/widgets/confirm_dialog.dart';
import 'package:hisab_sathi/features/contact_log/contact_log.dart';
import 'package:hisab_sathi/features/customer_detail/customer_form.dart';
import 'package:hisab_sathi/features/customer_detail/edit_entry_sheet.dart';
import 'package:hisab_sathi/features/customer_detail/reminder_sheet.dart';
import 'package:hisab_sathi/features/customer_detail/widgets/balance_card.dart';
import 'package:hisab_sathi/features/customer_detail/widgets/entry_buttons.dart';
import 'package:hisab_sathi/features/customer_detail/widgets/entry_list.dart';
import 'package:hisab_sathi/features/customer_detail/widgets/quick_action.dart';
import 'package:hisab_sathi/features/entries/entry_sheet.dart';
import 'package:hisab_sathi/features/installment/installment.dart';
import 'package:hisab_sathi/features/statement/statement_share.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class CustomerScreen extends StatefulWidget {
  const CustomerScreen({super.key, required this.id});
  final int id;

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final _store = Store.instance;
  List<Entry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final e = await _store.entriesOf(widget.id);
    if (mounted) setState(() => _entries = e);
  }

  Future<void> _addEntry(Customer c, EntryType type) async {
    final saved = await showEntrySheet(context, customer: c, type: type);
    if (saved == true) {
      await _load();
      if (!mounted) return;
      final updated = _store.byId(c.id);
      toast(
        context,
        type == EntryType.joma && updated != null && !updated.hasDue
            ? LedgerText.of(c.direction).allSettled
            : 'সেভ হয়েছে',
      );
    }
  }

  /// এন্ট্রিতে চাপলে: এডিট বা মুছুন।
  Future<void> _entryActions(Entry e) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.edit),
              title: const Text('এডিট করুন'),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: Icon(
                AppIcons.delete,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'মুছুন',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      final saved = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => EditEntrySheet(
          entry: e,
          customer: _store.byId(e.customerId),
          title: _entryWord(e),
        ),
      );
      if (saved == true) await _load();
    } else if (action == 'delete') {
      await _deleteEntry(e);
    }
  }

  Future<void> _deleteEntry(Entry e) async {
    final ok = await _confirm(
      'এন্ট্রি মুছবেন?',
      '${_entryWord(e)} ${taka(e.amount)} '
          '(${fmtDate(e.date)}) মুছে যাবে।',
    );
    if (ok) {
      await _store.deleteEntry(e);
      await _load();
    }
  }

  Future<void> _deleteCustomer(Customer c) async {
    final ok = await _confirm(
      '${c.name}-কে মুছবেন?',
      'এই ${LedgerText.of(c.direction).party}-এর সব হিসাব স্থায়ীভাবে মুছে যাবে।',
    );
    if (ok) {
      await _store.deleteCustomer(c.id);
      if (mounted) Navigator.pop(context);
    }
  }

  String _entryWord(Entry e) => entryWord(e.type);

  Future<bool> _confirm(String title, String body) =>
      confirmDelete(context, title, body);

  void _call(Customer c) => callAndLog(context, c);

  void _sms(Customer c) => smsAndLog(context, c);

  Future<void> _reminder(Customer c) async {
    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (_) => ReminderSheet(customer: c),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final c = _store.byId(widget.id);
        if (c == null) return const Scaffold();
        final cs = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  '${LedgerText.of(c.direction).name} খাতা • ${LedgerText.of(c.direction).party}',
                  style: TextStyle(
                    fontSize: FontSize.caption,
                    fontWeight: FontWeight.w500,
                    color: cs.primary,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'হিসাবের ছবি শেয়ার',
                icon: const Icon(AppIcons.share),
                onPressed: () => shareStatement(context, c),
              ),
              IconButton(
                tooltip: 'শুনুন',
                icon: const Icon(AppIcons.speak),
                onPressed: () => Voice.instance.say(context, customerSpeech(c)),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') showCustomerForm(context, customer: c);
                  if (v == 'delete') _deleteCustomer(c);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(AppIcons.edit),
                      title: Text('তথ্য এডিট'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(AppIcons.delete),
                      title: Text('মুছে ফেলুন'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.xs,
              Space.lg,
              Space.x2l,
            ),
            children: [
              BalanceCard(customer: c, onReminder: () => _reminder(c)),
              const SizedBox(height: Space.md),
              if (c.plan != null || c.hasDue) ...[
                InstallmentCard(customer: c),
                const SizedBox(height: Space.md),
              ],
              Row(
                children: [
                  QuickAction(
                    icon: AppIcons.call,
                    label: 'কল',
                    onTap: c.phone.isEmpty ? null : () => _call(c),
                  ),
                  // তাগাদা SMS শুধু পাওনা খাতায় — নিজের দেনার জন্য না
                  if (c.direction == Ledger.pabo) ...[
                    const SizedBox(width: Space.sm),
                    QuickAction(
                      icon: AppIcons.sms,
                      label: 'তাগাদা SMS',
                      onTap: c.phone.isEmpty || !c.hasDue
                          ? null
                          : () => _sms(c),
                    ),
                  ],
                  const SizedBox(width: Space.sm),
                  QuickAction(
                    icon: AppIcons.alarm,
                    label: 'রিমাইন্ডার',
                    onTap: c.hasDue ? () => _reminder(c) : null,
                  ),
                ],
              ),
              if (c.phone.isEmpty) ...[
                const SizedBox(height: Space.sm),
                TextButton.icon(
                  onPressed: () => showCustomerForm(context, customer: c),
                  icon: const Icon(AppIcons.addCall),
                  label: const Text('মোবাইল নম্বর যোগ করুন'),
                ),
              ],
              const SizedBox(height: Space.md),
              ContactHistoryTile(customer: c),
              const SizedBox(height: Space.xl),
              Text(
                'লেনদেনের হিসাব',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Space.sm),
              EntryList(
                entries: _entries,
                text: LedgerText.of(c.direction),
                onTap: _entryActions,
              ),
            ],
          ),
          bottomNavigationBar: EntryButtons(
            text: LedgerText.of(c.direction),
            onAdd: (type) => _addEntry(c, type),
          ),
        );
      },
    );
  }
}
