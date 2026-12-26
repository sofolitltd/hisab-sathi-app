import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/features/auth/auth_screen.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/sync/sync_service.dart';
import 'package:hisab_sathi/features/sync/sync_sheet.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';

/// সিঙ্কের অবস্থা দেখানো ক্লাউড বাটন — অ্যাপের বাকি আইকন বাটনের মতোই
/// Expressive tonal আইকন বাটন, শুধু আইকন আর রঙ অবস্থা অনুযায়ী বদলায়।
class SyncButton extends StatelessWidget {
  const SyncButton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: SyncService.instance,
      builder: (context, _) {
        final s = SyncService.instance;
        final (icon, color) = !s.loggedIn
            ? (AppIcons.syncOff, cs.onSurfaceVariant)
            : s.error != null
            ? (AppIcons.syncOff, cs.error)
            : s.syncing
            ? (AppIcons.syncing, cs.primary)
            : s.pending > 0
            ? (AppIcons.syncPending, cs.primary)
            : (AppIcons.synced, cs.primary);
        return IconButton.filledTonal(
          tooltip: 'অনলাইন সিঙ্ক',
          icon: Icon(icon, color: color),
          onPressed: () {
            // লগইন করা না থাকলে সরাসরি লগইন পেজে — ফোন/PIN আর এখানে
            // আলাদা করে চাওয়া হয় না। লগইন করা থাকলে সিঙ্ক শুরু ও শিটে অবস্থা।
            if (AuthService.instance.account == null) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
              );
              return;
            }
            unawaited(s.syncNow());
            showSyncSheet(context);
          },
        );
      },
    );
  }
}
