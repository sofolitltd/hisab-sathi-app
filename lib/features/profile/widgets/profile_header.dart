import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/profile/widgets/profile_avatar.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// প্রোফাইলের উপরের কার্ড। লগইন না থাকলে এখানেই লগইনের বাটন, যাতে নিচে
/// খুঁজতে না হয়; লগইন থাকলে নাম-ফোন, চাপলে প্রোফাইল এডিট।
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.account,
    required this.onLogin,
    required this.onEdit,
  });
  final Account? account;
  final VoidCallback onLogin, onEdit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final acc = account;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: acc == null ? onLogin : onEdit,
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Row(
            children: [
              if (acc == null)
                CircleAvatar(
                  radius: 28,
                  backgroundColor: cs.surfaceContainerHighest,
                  child: Icon(
                    AppIcons.person,
                    size: 28,
                    color: cs.onSurfaceVariant,
                  ),
                )
              else
                ProfileAvatar(acc, radius: 28),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      acc?.name ?? 'অতিথি',
                      style: t.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Space.xxs),
                    Text(
                      acc == null ? 'ব্যাকআপের জন্য লগইন করুন' : bn(acc.phone),
                      style: t.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Space.sm),
              if (acc == null)
                // সারির ভেতরের ছোট বাটন — থিমের পুরো-চওড়া মাপ এখানে চলে না।
                FilledButton(
                  onPressed: onLogin,
                  style: FilledButton.styleFrom(
                    sizeVariant: ButtonSizeVariant.small,
                    minimumSize: const Size(64, 40),
                  ),
                  child: const Text('লগইন'),
                )
              else
                Icon(AppIcons.edit, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
