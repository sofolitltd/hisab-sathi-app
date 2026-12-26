import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/voice/voice.dart';
import 'package:hisab_sathi/features/contact_log/contact_actions.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// কী বলল — এক চাপে নোটে বসানোর জন্য।
const _quickTags = [
  'ফোন ধরেনি',
  'নম্বর বন্ধ',
  'পরে দেবে বলেছে',
  'আংশিক দেবে',
  'এই সপ্তাহে দেবে',
  'মাসের শুরুতে দেবে',
  'দেখা করতে বলেছে',
];

/// নতুন রেকর্ড বা আগেরটা এডিট/মুছুন।
Future<void> showLogSheet(
  BuildContext context,
  Customer c, {
  ContactLog? log,
}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => LogSheet(customer: c, log: log),
);

class LogSheet extends StatefulWidget {
  const LogSheet({super.key, required this.customer, this.log});
  final Customer customer;
  final ContactLog? log;

  @override
  State<LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends State<LogSheet> {
  late ContactKind _kind = widget.log?.kind ?? ContactKind.visit;
  late final _note = TextEditingController(text: widget.log?.note);
  late DateTime _at = widget.log?.at ?? DateTime.now();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) {
    final parts = _note.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    parts.contains(tag) ? parts.remove(tag) : parts.add(tag);
    setState(() => _note.text = parts.join(', '));
  }

  Future<void> _pickAt() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
    );
    setState(() {
      final time = t ?? TimeOfDay.fromDateTime(_at);
      _at = DateTime(d.year, d.month, d.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    final store = Store.instance;
    final log = widget.log;
    if (log == null) {
      await store.addLog(widget.customer.id, _kind, note: _note.text, at: _at);
    } else {
      await store.updateLog(log.id, kind: _kind, note: _note.text, at: _at);
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await Store.instance.deleteLog(widget.log!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = TextStyle(
      fontWeight: FontWeight.w600,
      color: cs.onSurfaceVariant,
    );
    final picked = _note.text.split(',').map((s) => s.trim()).toSet();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.log == null ? 'যোগাযোগ লিখুন' : 'যোগাযোগ এডিট',
              style: const TextStyle(
                fontSize: FontSize.title,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.customer.name,
              style: TextStyle(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: Space.lg),
            Text('কীভাবে', style: label),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final k in ContactKind.values)
                  if (k != ContactKind.due || _kind == k)
                    ChoiceChip(
                      avatar: Icon(contactIcon(k), size: 18),
                      label: Text(contactLabel(k)),
                      selected: _kind == k,
                      onSelected: (_) => setState(() => _kind = k),
                    ),
              ],
            ),
            const SizedBox(height: Space.lg),
            Text('কী বলল', style: label),
            const SizedBox(height: Space.sm),
            Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (final tag in _quickTags)
                  FilterChip(
                    label: Text(tag),
                    selected: picked.contains(tag),
                    onSelected: (_) => _toggleTag(tag),
                  ),
              ],
            ),
            const SizedBox(height: Space.md),
            TextField(
              controller: _note,
              minLines: 1,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'নোট (ঐচ্ছিক)',
                prefixIcon: const Icon(AppIcons.note),
                suffixIcon: MicButton(
                  onFinal: (t) => setState(
                    () => _note.text = [
                      _note.text.trim(),
                      t,
                    ].where((s) => s.isNotEmpty).join(', '),
                  ),
                  onText: (_) {},
                ),
              ),
            ),
            const SizedBox(height: Space.xs),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(AppIcons.date),
              title: Text(fmtDateTime(_at)),
              trailing: const Text('বদলান'),
              onTap: _pickAt,
            ),
            const SizedBox(height: Space.sm),
            Row(
              children: [
                if (widget.log != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: cs.error,
                        side: BorderSide(color: cs.error),
                      ),
                      onPressed: _delete,
                      icon: const Icon(AppIcons.delete),
                      label: const Text('মুছুন'),
                    ),
                  ),
                  const SizedBox(width: Space.md),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(AppIcons.check),
                    label: const Text('সেভ করুন'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
