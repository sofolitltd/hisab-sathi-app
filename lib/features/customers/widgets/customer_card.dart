import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/widgets/name_avatar.dart';
import 'package:hisab_sathi/features/customer_detail/customer_navigation.dart';
import 'package:hisab_sathi/features/installment/installment.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// কাস্টমারের কার্ড — তালিকা ও হোমের খোঁজে একই রকম।
class CustomerCard extends StatelessWidget {
  const CustomerCard({
    super.key,
    required this.customer,
    this.onTap,
    this.highlighted = false,
    this.speaking = false,
  });
  final Customer customer;

  /// না দিলে কাস্টমারের খাতা খোলে।
  final VoidCallback? onTap;

  /// শোনার তালিকায় এখন যাকে পড়ছে — রঙিন বর্ডার, পড়ার সময় নামের পাশে স্পিকার।
  final bool highlighted, speaking;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final cs = Theme.of(context).colorScheme;

    final String subtitle;
    if (!c.hasDue) {
      subtitle = c.balance < 0
          ? LedgerText.of(c.direction).advance
          : '${LedgerText.of(c.direction).addTitle} নেই';
    } else if (c.onPlan) {
      final s = c.planStatus!;
      subtitle = s.behindCount > 0
          ? '${bn(s.behindCount)} কিস্তি পিছিয়ে • ${planNextLine(c)}'
          : planNextLine(c);
    } else if (c.dueDate != null) {
      subtitle = dueLabel(c.dueDate!, c.direction);
    } else {
      subtitle = 'তারিখ ঠিক হয়নি';
    }
    final reminderOn =
        c.hasDue &&
        c.reminderAt != null &&
        c.reminderAt!.isAfter(DateTime.now());

    return Card(
      clipBehavior: Clip.antiAlias,
      color: highlighted ? cs.primaryContainer.withValues(alpha: .45) : null,
      shape: highlighted
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(color: cs.primary, width: 1.5),
            )
          : null,
      child: InkWell(
        onTap: onTap ?? () => openCustomer(context, c.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.lg,
            vertical: Space.md,
          ),
          child: Row(
            children: [
              NameAvatar(c),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  // উচ্চতা বাঁধা জায়গায় (শোনার তালিকা) যেন পুরোটা না নেয়
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (speaking) ...[
                          Icon(AppIcons.speak, size: 18, color: cs.primary),
                          const SizedBox(width: Space.xs),
                        ],
                        Flexible(
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: FontSize.body,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (c.hasDue && c.lastBakiAt != null)
                      Text(
                        lastBakiLabel(c),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: FontSize.small,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    Row(
                      children: [
                        if (reminderOn) ...[
                          Icon(AppIcons.reminder, size: 14, color: cs.primary),
                          const SizedBox(width: Space.xs),
                        ],
                        Flexible(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: FontSize.small,
                              color: !c.hasDue
                                  ? cs.onSurfaceVariant
                                  : c.onPlan && c.planStatus!.behindCount > 0
                                  ? cs.error
                                  : dueColor(context, c.dueDate),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    c.hasDue ? taka(c.balance) : '—',
                    style: TextStyle(
                      fontSize: FontSize.body,
                      fontWeight: FontWeight.w700,
                      color: c.hasDue
                          ? ledgerAccent(
                              c.direction,
                              Theme.of(context).brightness,
                            )
                          : cs.onSurfaceVariant,
                    ),
                  ),
                  if (c.hasDue)
                    Text(
                      c.direction == Ledger.debo ? 'দেব' : 'পাব',
                      style: TextStyle(
                        fontSize: FontSize.caption,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
