import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/installment/plan_labels.dart';
import 'package:hisab_sathi/features/installment/plan_sheet.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// কাস্টমার পাতায় কিস্তির অবস্থা — না থাকলে শুরু করার বাটন।
class InstallmentCard extends StatelessWidget {
  const InstallmentCard({super.key, required this.customer});
  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final c = customer;
    final cs = Theme.of(context).colorScheme;
    final plan = c.plan;
    final s = c.planStatus;

    if (plan == null || s == null) {
      if (!c.hasDue) return const SizedBox.shrink();
      return Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => showPlanSheet(context, c),
          leading: CircleAvatar(
            backgroundColor: cs.primary.withValues(alpha: .1),
            child: Icon(AppIcons.recurring, color: cs.primary, size: 20),
          ),
          title: Text(
            'কিস্তিতে ${planVerb(c.direction)} করুন',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: const Text('ছোট ছোট কিস্তিতে দেওয়া সহজ হয়'),
          trailing: const Icon(AppIcons.chevronRight),
        ),
      );
    }

    final done = s.done || !c.hasDue;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showPlanSheet(context, c),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.lg,
            Space.md,
            Space.sm,
            Space.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(AppIcons.recurring, color: cs.primary, size: 20),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Text(
                      'কিস্তি: ${taka(plan.amount)} ${planEveryLabel(plan.every)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(AppIcons.edit, size: 18, color: cs.onSurfaceVariant),
                  const SizedBox(width: Space.sm),
                ],
              ),
              const SizedBox(height: Space.md),
              Padding(
                padding: const EdgeInsets.only(right: Space.sm),
                child: LinearProgressIndicator(
                  value: (s.paid / plan.total).clamp(0, 1),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(AppRadius.xs),
                  color: done ? jomaColor : cs.primary,
                ),
              ),
              const SizedBox(height: Space.sm),
              Text(
                '${bn(s.paidCount)}/${bn(plan.count)} কিস্তি দেওয়া • '
                '${taka(s.paid)} / ${taka(plan.total)}',
                style: TextStyle(
                  fontSize: FontSize.small,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: Space.sm),
              if (done)
                Text(
                  'সব কিস্তি দেওয়া হয়েছে ✓',
                  style: TextStyle(
                    color: jomaColor,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else ...[
                Text(
                  'পরের কিস্তি: ${taka(s.nextAmount)} • ${fmtDate(s.nextDate)}'
                  ' (${dueLabel(s.nextDate, c.direction)})',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: dueColor(context, s.nextDate),
                  ),
                ),
                if (s.behindCount > 0)
                  Text(
                    '${bn(s.behindCount)} কিস্তি পিছিয়ে — ${taka(s.behind)}',
                    style: TextStyle(
                      color: cs.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
