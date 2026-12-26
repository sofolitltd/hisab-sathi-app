import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/features/app_lock/app_lock.dart';

/// লক থাকলে পুরো অ্যাপের ওপরে লক স্ক্রিন — নিচের পাতা তৈরি থাকে, খুললেই
/// যেখানে ছিলেন সেখানে ফেরেন।
class AppLockGate extends StatelessWidget {
  const AppLockGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: AppLock.instance,
    builder: (context, _) => Stack(
      children: [
        child,
        if (AppLock.instance.locked)
          const Positioned.fill(child: _LockScreen()),
      ],
    ),
  );
}

class _LockScreen extends StatefulWidget {
  const _LockScreen();

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  @override
  void initState() {
    super.initState();
    // খোলার সাথে সাথেই আঙুলের ছাপ চায়, বাটন চাপতে হয় না।
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => AppLock.instance.unlock(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.x2l),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/logo/logo_256.png', width: 84, height: 84),
                const SizedBox(height: Space.lg),
                Text(
                  'হিসাব সাথী লক করা আছে',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: Space.sm),
                Text(
                  'খুলতে আঙুলের ছাপ বা ফোনের লক দিন',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: Space.x2l),
                FilledButton.icon(
                  onPressed: AppLock.instance.unlock,
                  icon: const Icon(AppIcons.appLock),
                  label: const Text('খুলুন'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
