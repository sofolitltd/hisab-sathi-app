import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/features/home/quick_add.dart';

/// একটা সংখ্যা — লেবেল, অঙ্ক, রঙ; চাপলে কোথাও যেতে পারে।
class KhataStat {
  const KhataStat(this.label, this.value, this.color, {this.onTap});
  final String label, value;
  final Color color;
  final VoidCallback? onTap;
}

/// "খাতা কার্ড" — আয়-ব্যয় আর দেনা-পাওনা, দুটো খাতাই একই চেহারায়:
/// ওপরে শিরোনাম, তার নিচে দুই-তিনটা সংখ্যা, ঐচ্ছিক এক লাইনের নোট, আর
/// নিচে দুটো বড় রঙিন বাটন (টাকা আসা / টাকা যাওয়া)। হোমে আর প্রতিটা ট্যাবের
/// ওপরে হুবহু এটাই বসে, তাই চারটা কাজ (আয়, ব্যয়, পেলাম, দিলাম) সবখানে এক।
class KhataCard extends StatelessWidget {
  const KhataCard({
    super.key,
    required this.title,
    required this.stats,
    required this.actions,
    this.note,
    this.noteColor,
    this.onOpen,
    this.onSpeak,
  });

  final String title;
  final List<KhataStat> stats;

  /// ঠিক দুটো — প্রথমটা টাকা আসা, দ্বিতীয়টা টাকা যাওয়া।
  final List<QuickAdd> actions;
  final String? note;
  final Color? noteColor;

  /// শিরোনামের পাশের "সব দেখুন" — খাতার ট্যাবে নিয়ে যায়। ট্যাবের ভেতরে নেই।
  final VoidCallback? onOpen;

  /// "শুনুন" — খাতার সারাংশ জোরে পড়ে শোনায় (দেওয়া থাকলে)।
  final VoidCallback? onSpeak;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: FontSize.bodyLarge,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onSpeak != null)
                  IconButton(
                    tooltip: 'শুনুন',
                    visualDensity: VisualDensity.compact,
                    onPressed: onSpeak,
                    icon: const Icon(AppIcons.speak),
                  ),
                if (onOpen != null)
                  InkWell(
                    borderRadius: AppRadius.all(AppRadius.sm),
                    onTap: onOpen,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.xs,
                        vertical: Space.xxs,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'সব দেখুন',
                            style: TextStyle(
                              fontSize: FontSize.small,
                              fontWeight: FontWeight.w600,
                              color: cs.primary,
                            ),
                          ),
                          Icon(
                            AppIcons.chevronRight,
                            size: 16,
                            color: cs.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: Space.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in stats) Expanded(child: _Stat(stat: s)),
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: Space.sm),
              Text(
                note!,
                style: TextStyle(
                  fontSize: FontSize.small,
                  color: noteColor ?? cs.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: Space.lg),
            Row(
              children: [
                for (final (i, a) in actions.indexed) ...[
                  if (i > 0) const SizedBox(width: Space.md),
                  Expanded(child: _ActionButton(action: a)),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.stat});
  final KhataStat stat;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          stat.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: FontSize.small,
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: Space.xxs),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            stat.value,
            style: TextStyle(
              fontSize: FontSize.title,
              fontWeight: FontWeight.w700,
              color: stat.color,
            ),
          ),
        ),
      ],
    );
    if (stat.onTap == null) return body;
    return InkWell(
      borderRadius: AppRadius.all(AppRadius.sm),
      onTap: stat.onTap,
      child: body,
    );
  }
}

/// রঙিন tonal বাটন — কাজের নিজের রঙে হালকা পটভূমি, একই আইকন।
class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.action});
  final QuickAdd action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = action.color(cs);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return FilledButton.icon(
      onPressed: () => action.run(context),
      icon: Icon(action.icon),
      label: Text(action.label, maxLines: 1),
      style: FilledButton.styleFrom(
        backgroundColor: color.withValues(alpha: dark ? .24 : .14),
        foregroundColor: color,
        minimumSize: const Size.fromHeight(52),
      ),
    );
  }
}
