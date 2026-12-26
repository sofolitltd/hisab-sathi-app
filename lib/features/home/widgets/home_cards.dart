import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// হোমের সেকশন শিরোনাম — ডানে ঐচ্ছিক ছোট লিংক ("সব দেখুন")।
class HomeSectionTitle extends StatelessWidget {
  const HomeSectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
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
      if (action != null)
        InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: onAction,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Space.sm,
              vertical: Space.xs,
            ),
            child: Text(
              '$action ›',
              style: TextStyle(
                fontSize: FontSize.small,
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
    ],
  );
}

/// "আজ করণীয়" — একটা লাইনের সতর্কতা, চাপলে দেনা-পাওনা ট্যাবে যায়।
class AttentionCard extends StatelessWidget {
  const AttentionCard({super.key, required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      onTap: onTap,
      leading: const Icon(AppIcons.reminder, color: Color(0xFFB45309)),
      title: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: const Text('আদায়/পরিশোধ দেখুন'),
      trailing: const Icon(AppIcons.chevronRight),
    ),
  );
}
