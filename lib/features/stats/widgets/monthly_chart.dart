import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/features/stats/stats_period.dart';
import 'package:hisab_sathi/features/stats/widgets/stats_section.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class MonthlyChart extends StatelessWidget {
  const MonthlyChart({super.key, required this.months, required this.ledger});
  final List<StatsMonth> months;
  final Ledger ledger;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final maxV = months.fold<double>(
      0,
      (m, e) => math.max(m, math.max(e.baki, e.joma)),
    );
    const barMax = 120.0;

    Widget bar(double v, Color color) => Container(
      width: 12,
      height: maxV <= 0 ? 2 : math.max(2, v / maxV * barMax),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xs),
        ),
      ),
    );

    return StatsSection(
      title: 'গত ৬ মাস',
      icon: AppIcons.chart,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, 0),
          child: Row(
            children: [
              _legend(bakiColor, LedgerText.of(ledger).added),
              const SizedBox(width: Space.lg),
              _legend(jomaColor, LedgerText.of(ledger).reduceTitle),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.sm,
            Space.lg,
            Space.sm,
            Space.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final m in months)
                Expanded(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          bar(m.baki, bakiColor),
                          const SizedBox(width: Space.xs),
                          bar(m.joma, jomaColor),
                        ],
                      ),
                      const SizedBox(height: Space.sm),
                      Text(
                        DateFormat('MMM', 'bn').format(m.month),
                        style: TextStyle(
                          fontSize: FontSize.caption,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legend(Color c, String label) => Row(
    children: [
      CircleAvatar(radius: 5, backgroundColor: c),
      const SizedBox(width: Space.sm),
      Text(label, style: const TextStyle(fontSize: FontSize.small)),
    ],
  );
}
