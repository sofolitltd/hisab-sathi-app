import 'package:material_ui/material_ui.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// শিটের মাথা — দিকের আইকন, শিরোনাম, কার নামে, আর বন্ধ বোতাম।
class EntrySheetHeader extends StatelessWidget {
  const EntrySheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.isBaki,
  });
  final String title;
  final String? subtitle;
  final Color accent;
  final bool isBaki;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: accent.withValues(alpha: .12),
          child: Icon(isBaki ? AppIcons.gave : AppIcons.got, color: accent),
        ),
        const SizedBox(width: Space.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: FontSize.title,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null)
                Text(subtitle!, style: TextStyle(color: cs.onSurfaceVariant)),
            ],
          ),
        ),
        IconButton(
          tooltip: 'বন্ধ করুন',
          icon: const Icon(AppIcons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
