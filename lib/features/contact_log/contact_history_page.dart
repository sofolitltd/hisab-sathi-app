import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/features/contact_log/contact_actions.dart';
import 'package:hisab_sathi/features/contact_log/log_sheet.dart';
import 'package:hisab_sathi/features/contact_log/logs_loader.dart';
import 'package:hisab_sathi/features/contact_log/widgets/log_widgets.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// একজন কাস্টমারের সব কল, মেসেজ, তাগাদা — নতুনটা উপরে।
class ContactHistoryPage extends StatefulWidget {
  const ContactHistoryPage({super.key, required this.customer});
  final Customer customer;

  @override
  State<ContactHistoryPage> createState() => _ContactHistoryPageState();
}

class _ContactHistoryPageState extends State<ContactHistoryPage>
    with LogsLoader {
  @override
  int get customerId => widget.customer.id;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = widget.customer;
    final list = logs;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('যোগাযোগের ইতিহাস'),
            Text(
              c.name,
              style: TextStyle(
                fontSize: FontSize.caption,
                fontWeight: FontWeight.w500,
                color: cs.primary,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.sm,
            Space.lg,
            Space.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: compactButtonStyle,
                  onPressed: c.phones.isEmpty
                      ? null
                      : () => callAndLog(context, c),
                  child: const OneLine(AppIcons.call, 'কল'),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: OutlinedButton(
                  style: compactButtonStyle,
                  onPressed: c.phones.isEmpty
                      ? null
                      : () => smsAndLog(context, c),
                  child: const OneLine(AppIcons.sms, 'মেসেজ'),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: FilledButton(
                  style: compactButtonStyle,
                  onPressed: () => showLogSheet(context, c),
                  child: const OneLine(AppIcons.add, 'যোগ করুন'),
                ),
              ),
            ],
          ),
        ),
      ),
      body: list == null
          ? const SizedBox.shrink()
          : list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.x3l),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      AppIcons.history,
                      size: 64,
                      color: cs.primary.withValues(alpha: .5),
                    ),
                    const SizedBox(height: Space.md),
                    const Text(
                      'এখনো কোনো যোগাযোগ লেখা নেই',
                      style: TextStyle(
                        fontSize: FontSize.bodyLarge,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                    Text(
                      'কল বা তাগাদা SMS দিলে নিজে থেকেই এখানে লেখা থাকবে। '
                      'সরাসরি তাগাদা দিলে "যোগ করুন" চেপে লিখে রাখুন।',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.lg,
                Space.xs,
                Space.lg,
                Space.lg,
              ),
              children: [
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      for (var i = 0; i < list.length; i++) ...[
                        if (i > 0) const Divider(height: 1, indent: 72),
                        LogTile(
                          log: list[i],
                          onTap: () => showLogSheet(context, c, log: list[i]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Space.sm),
                Text(
                  'এডিট বা মুছতে চাপুন',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: FontSize.caption,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
  }
}
