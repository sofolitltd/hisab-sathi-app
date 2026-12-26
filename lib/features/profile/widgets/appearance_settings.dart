import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/text_size.dart';

/// প্রোফাইলের "দেখা ও লেখা" — থিম আর লেখার আকার। দুটোরই ডিফল্ট ফোনের
/// সেটিং; বাছাই করলেই পুরো অ্যাপে সাথে সাথে বদলায়।
class AppearanceSettings extends StatelessWidget {
  const AppearanceSettings({super.key});

  static const _phone = 'ফোনের সেটিং অনুযায়ী';

  @override
  Widget build(BuildContext context) {
    final s = TextSizeService.instance;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => SectionCard(
        title: 'দেখা ও লেখা',
        children: [
          ListTile(
            leading: const Icon(AppIcons.theme),
            title: const Text('থিম'),
            subtitle: Text(s.theme?.label ?? _phone),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => _choose<ThemeChoice>(
              context,
              title: 'থিম',
              options: ThemeChoice.values,
              label: (t) => t.label,
              current: () => s.theme,
              onPick: s.setTheme,
            ),
          ),
          ListTile(
            leading: const Icon(AppIcons.textSize),
            title: const Text('লেখার আকার'),
            subtitle: Text(s.choice?.label ?? _phone),
            trailing: const Icon(AppIcons.chevronRight),
            onTap: () => _choose<TextSize>(
              context,
              title: 'লেখার আকার',
              options: TextSize.values,
              label: (t) => t.label,
              current: () => s.choice,
              onPick: s.set,
              // নমুনা — বাছাই করলেই এখানেই বদল দেখা যায়।
              preview: 'আজকের বাজার ৳ ১,২৫০ — করিমের কাছে বাকি ৳ ৫০০',
            ),
          ),
        ],
      ),
    );
  }

  /// এক রকম বাছাইয়ের শিট — প্রথমে "ফোনের সেটিং অনুযায়ী" (ডিফল্ট), তারপর বাকি।
  Future<void> _choose<T>(
    BuildContext context, {
    required String title,
    required List<T> options,
    required String Function(T) label,
    required T? Function() current,
    required Future<void> Function(T?) onPick,
    String? preview,
  }) => showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => ListenableBuilder(
      listenable: TextSizeService.instance,
      builder: (ctx, _) {
        final cs = Theme.of(ctx).colorScheme;
        final now = current();
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.page,
                    0,
                    Space.page,
                    Space.md,
                  ),
                  child: Text(
                    title,
                    style: Theme.of(ctx).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (preview != null) ...[
                  Card(
                    margin: const EdgeInsets.symmetric(horizontal: Space.page),
                    color: cs.surfaceContainerHigh,
                    child: Padding(
                      padding: const EdgeInsets.all(Space.lg),
                      child: Text(
                        preview,
                        style: const TextStyle(fontSize: FontSize.body),
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.sm),
                ],
                for (final o in <T?>[null, ...options])
                  ListTile(
                    leading: Icon(
                      o == now ? AppIcons.radioOn : AppIcons.radioOff,
                      color: o == now ? cs.primary : null,
                    ),
                    title: Text(o == null ? _phone : label(o)),
                    subtitle: o == null
                        ? const Text('ডিফল্ট — বেশিরভাগ মানুষ এটাই রাখেন')
                        : null,
                    onTap: () => onPick(o),
                  ),
                const SizedBox(height: Space.sm),
              ],
            ),
          ),
        );
      },
    ),
  );
}
