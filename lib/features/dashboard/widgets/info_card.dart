import 'package:material_ui/material_ui.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

class InfoCard extends StatelessWidget {
  const InfoCard({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Row(
          children: [
            Icon(icon, color: cs.primary),
            const SizedBox(width: Space.md),
            Expanded(
              child: Text(text, style: TextStyle(color: cs.onSurfaceVariant)),
            ),
          ],
        ),
      ),
    );
  }
}
