import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/tokens.dart';

/// Expressive আকারের পটভূমিতে রঙিন আইকন — দ্রুত কাজের বাটন, রিপোর্টের টাইল
/// ইত্যাদিতে একই চেহারা রাখতে। আকার বদলালে চেনা সহজ হয় (যেমন বিক্রয় সবসময়
/// একই আকারে), তাই ডাকার জায়গা থেকে [shape] দিন।
class ShapedIcon extends StatelessWidget {
  const ShapedIcon({
    super.key,
    required this.icon,
    required this.color,
    this.shape,
    this.size = 56,
  });

  final IconData icon;
  final Color color;

  /// [MaterialShapes]-এর যেকোনো আকার; না দিলে গোল-কোণা চৌকো।
  final RoundedPolygon? shape;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: color.withValues(alpha: dark ? .24 : .14),
        shape: MaterialShapeBorder(shape: shape ?? MaterialShapes.square),
      ),
      child: Icon(icon, color: color, size: size * .46),
    );
  }
}

/// আইকন + লেবেল (+ ঐচ্ছিক সাবটাইটেল) — গ্রিডে বা সারিতে বসানোর মতো চাপার বাটন।
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.shape,
    this.subtitle,
    this.iconSize = 56,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final Color color;
  final RoundedPolygon? shape;
  final VoidCallback onTap;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: AppRadius.all(AppRadius.lg),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: Space.sm,
          horizontal: Space.xs,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShapedIcon(icon: icon, color: color, shape: shape, size: iconSize),
            const SizedBox(height: Space.sm),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: FontSize.small,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: FontSize.caption,
                  color: cs.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// পাতা লোড হওয়ার সময় মাঝখানে Expressive লোডিং চিহ্ন।
class AppLoading extends StatelessWidget {
  const AppLoading({super.key});

  @override
  Widget build(BuildContext context) => const Center(child: LoadingIndicator());
}

/// শিরোনামসহ একটা কার্ডে সাজানো সারি — প্রোফাইল, রিপোর্ট, সেটিংস সবখানে একই।
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.xs, 0, Space.xs, Space.sm),
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}

/// ডায়ালগের বাটনগুলো — সব পুরো চওড়া, ওপর-নিচে: আসল কাজ সবার ওপরে, তার
/// নিচে বড় বর্ডারের "বাতিল"। পাশাপাশি ছোট লেখার বাটন নয়, যাতে আঙুলে চাপা
/// সহজ আর সব ডায়ালগ এক রকম। `AlertDialog(actions: [DialogButtons(...)])`।
class DialogButtons extends StatelessWidget {
  const DialogButtons({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0) const SizedBox(height: Space.sm),
          c,
        ],
      ],
    ),
  );
}

/// মোছা, লগআউটের মতো ফেরানো যায় না এমন কাজের লাল বাটন।
ButtonStyle dangerButtonStyle(BuildContext context) {
  final cs = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: cs.error,
    foregroundColor: cs.onError,
  );
}

/// টাকার অঙ্কের লেখা — অন্য ঘরের সমান মাপ (বড় নয়), শুধু মোটা ও রঙিন, যাতে
/// ফর্মে সব ঘর এক উচ্চতার থাকে অথচ অঙ্কটা চোখে পড়ে।
TextStyle amountTextStyle(Color color) => TextStyle(
  fontSize: FontSize.body,
  fontWeight: FontWeight.w700,
  color: color,
);
