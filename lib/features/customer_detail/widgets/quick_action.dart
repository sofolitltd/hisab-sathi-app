import 'package:material_ui/material_ui.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class QuickAction extends StatelessWidget {
  const QuickAction({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Expanded(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.md),
            child: Column(
              children: [
                Icon(icon, color: enabled ? cs.primary : cs.outline),
                const SizedBox(height: Space.xs),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: FontSize.small,
                    color: enabled ? cs.onSurface : cs.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
