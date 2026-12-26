import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/user_type.dart';

/// "আপনি কে?" — প্রথমবার ঢুকলে (বা প্রোফাইল থেকে বদলাতে) ব্যবহারকারীর ধরন
/// বাছাই। এ থেকে আয়-ব্যয়ের তৈরি ক্যাটেগরি আসে আর দোকানের অংশ দেখায়/লুকায়।
class UserTypeScreen extends StatelessWidget {
  const UserTypeScreen({super.key, this.changing = false});

  /// true = প্রোফাইল থেকে বদলানো (বাছাইয়ের পর পেছনে ফেরে)।
  final bool changing;

  Future<void> _pick(BuildContext context, UserType t) async {
    HapticFeedback.selectionClick();
    await UserTypeService.instance.set(t);
    if (changing && context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final current = UserTypeService.instance.current;
    return Scaffold(
      appBar: changing ? AppBar(title: const Text('আপনি কে?')) : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Space.page,
            Space.x2l,
            Space.page,
            Space.x2l,
          ),
          children: [
            if (!changing) ...[
              Image.asset('assets/logo/logo_256.png', width: 56, height: 56),
              const SizedBox(height: Space.xl),
              Text(
                'হিসাব সাথীতে স্বাগতম',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: Space.sm),
            ],
            Text(
              'আপনি কে? সেই অনুযায়ী আয়-ব্যয়ের ক্যাটেগরি সাজিয়ে দেওয়া হবে। '
              'পরে প্রোফাইল থেকে বদলানো যাবে।',
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontSize: FontSize.body,
              ),
            ),
            const SizedBox(height: Space.x2l),
            for (final t in UserType.values)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.md),
                child: _TypeCard(
                  type: t,
                  selected: t == current,
                  onTap: () => _pick(context, t),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// একটা ধরনের কার্ড — বাকি অ্যাপের মতো বর্ডার ছাড়া কার্ড, Expressive আকারের
/// আইকন। বাছাই করা থাকলে হালকা ব্র্যান্ড রঙে ভরা আর টিক চিহ্ন।
class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final UserType type;
  final bool selected;
  final VoidCallback onTap;

  /// প্রতিটা ধরনের আলাদা আকার — রঙ একই (ব্র্যান্ড), তাই আকারেই চেনা যায়।
  RoundedPolygon get _shape => switch (type) {
    UserType.business => MaterialShapes.cookie9Sided,
    UserType.job => MaterialShapes.cookie4Sided,
    UserType.student => MaterialShapes.clover4Leaf,
    UserType.family => MaterialShapes.flower,
  };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = selected ? cs.onPrimaryContainer : cs.onSurface;
    return Card(
      color: selected ? cs.primaryContainer : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            children: [
              ShapedIcon(
                icon: type.icon,
                color: selected ? cs.onPrimaryContainer : cs.primary,
                shape: _shape,
              ),
              const SizedBox(width: Space.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.label,
                      style: TextStyle(
                        fontSize: FontSize.bodyLarge,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(
                      type.description,
                      style: TextStyle(
                        fontSize: FontSize.small,
                        color: selected
                            ? cs.onPrimaryContainer.withValues(alpha: .8)
                            : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              Icon(
                selected ? AppIcons.selected : AppIcons.chevronRight,
                color: selected ? cs.primary : cs.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
