import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/user_type.dart';

/// "আপনি কে?" — প্রথমবার ঢুকলে (বা প্রোফাইল থেকে বদলাতে) ব্যবহারকারীর ধরন
/// বাছাই। এ থেকে আয়-ব্যয়ের তৈরি ক্যাটেগরি আসে আর দোকানের অংশ দেখায়/লুকায়।
class UserTypeScreen extends StatelessWidget {
  const UserTypeScreen({super.key, this.changing = false});

  /// true = প্রোফাইল থেকে বদলানো (বাছাইয়ের পর পেছনে ফেরে)।
  final bool changing;

  Future<void> _pick(BuildContext context, UserType t) async {
    await UserTypeService.instance.set(t);
    if (changing && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final current = UserTypeService.instance.current;
    return Scaffold(
      appBar: changing ? AppBar(title: const Text('আপনি কে?')) : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            if (!changing) ...[
              Text(
                'হিসাব সাথীতে স্বাগতম',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              'আপনি কে? সেই অনুযায়ী আয়-ব্যয়ের ক্যাটেগরি সাজিয়ে দেওয়া হবে। '
              'পরে প্রোফাইল থেকে বদলানো যাবে।',
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 15),
            ),
            const SizedBox(height: 20),
            for (final t in UserType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: t == current ? cs.primary : cs.outlineVariant,
                      width: t == current ? 2 : 1,
                    ),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: cs.primaryContainer,
                      child: Icon(t.icon, color: cs.onPrimaryContainer),
                    ),
                    title: Text(
                      t.label,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(t.description),
                    trailing: t == current
                        ? Icon(Icons.check_circle_rounded, color: cs.primary)
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pick(context, t),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
