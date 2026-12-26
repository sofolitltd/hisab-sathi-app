import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/features/sync/sync_button.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// উপরের বার — লোগো, অ্যাপের নাম, সিঙ্ক বাটন আর প্রোফাইলের বৃত্ত।
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.onProfileTap});

  /// প্রোফাইলের বৃত্তে চাপলে প্রোফাইল পাতা খোলে।
  final VoidCallback onProfileTap;

  static const _logo = 30.0;
  static const _radius = 8.0;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.sm,
        Space.md,
        Space.xxs,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(_radius),
            child: Image.asset(
              'assets/logo/logo_256.png',
              width: _logo,
              height: _logo,
            ),
          ),
          const SizedBox(width: Space.sm),
          const Expanded(
            child: Text(
              'হিসাব সাথী',
              style: TextStyle(
                fontSize: FontSize.title,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SyncButton(),
          const SizedBox(width: Space.xs),
          // প্রোফাইল আর ট্যাব নয় — Gmail-এর মতো ওপরের ডান কোণের বৃত্ত।
          IconButton.filledTonal(
            tooltip: 'প্রোফাইল',
            onPressed: onProfileTap,
            icon: const Icon(AppIcons.person),
          ),
        ],
      ),
    );
  }
}
