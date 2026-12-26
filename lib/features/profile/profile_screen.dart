import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/auth/auth_screen.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/onboarding/user_type_screen.dart';
import 'package:hisab_sathi/features/profile/change_pin_sheet.dart';
import 'package:hisab_sathi/features/profile/edit_profile_sheet.dart';
import 'package:hisab_sathi/features/profile/widgets/app_data_settings.dart';
import 'package:hisab_sathi/features/profile/widgets/notification_settings.dart';
import 'package:hisab_sathi/features/profile/widgets/profile_header.dart';
import 'package:hisab_sathi/features/profile/widgets/appearance_settings.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/features/purchase_sale/product_list_screen.dart';
import 'package:hisab_sathi/features/sync/sync_service.dart';
import 'package:hisab_sathi/features/sync/sync_sheet.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';

/// প্রোফাইল: উপরে নিজের তথ্য (অতিথি হলে লগইন), তারপর আয়-ব্যয়ের ধরন,
/// নোটিফিকেশন আর লগইন থাকলে অ্যাকাউন্ট (সিঙ্ক, PIN, লগআউট)।
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('প্রোফাইল')),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          auth,
          Store.instance,
          SyncService.instance,
          UserTypeService.instance,
        ]),
        builder: (context, _) {
          final acc = auth.account;
          final type = UserTypeService.instance.current;
          final shop = UserTypeService.instance.isShop;
          final cs = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.lg,
              Space.sm,
              Space.lg,
              Space.x3l,
            ),
            children: [
              ProfileHeader(
                account: acc,
                onLogin: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                ),
                onEdit: () => _editProfile(context, acc!),
              ),
              const SizedBox(height: Space.lg),
              SectionCard(
                title: 'আয়-ব্যয়',
                children: [
                  ListTile(
                    leading: Icon(type?.icon ?? AppIcons.userType),
                    title: const Text('আপনি কে?'),
                    subtitle: Text(type?.label ?? 'বাছাই করা হয়নি'),
                    trailing: const Icon(AppIcons.chevronRight),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const UserTypeScreen(changing: true),
                      ),
                    ),
                  ),
                  if (shop)
                    ListTile(
                      leading: const Icon(AppIcons.product),
                      title: const Text('প্রোডাক্ট লিস্ট'),
                      subtitle: const Text('পণ্য ও দাম'),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ProductListScreen(),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.lg),
              const AppearanceSettings(),
              const SizedBox(height: Space.lg),
              const NotificationSettings(),
              const SizedBox(height: Space.lg),
              const AppDataSettings(),
              if (acc != null) ...[
                const SizedBox(height: Space.lg),
                SectionCard(
                  title: 'অ্যাকাউন্ট',
                  children: [
                    ListTile(
                      leading: const Icon(AppIcons.syncing),
                      title: const Text('ব্যাকআপ ও সিঙ্ক'),
                      subtitle: Text(
                        SyncService.instance.loggedIn ? 'চালু' : 'বন্ধ',
                      ),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: () => showSyncSheet(context),
                    ),
                    ListTile(
                      leading: const Icon(AppIcons.pin),
                      title: const Text('PIN বদলান'),
                      trailing: const Icon(AppIcons.chevronRight),
                      onTap: () => _changePin(context),
                    ),
                    ListTile(
                      leading: Icon(AppIcons.logout, color: cs.error),
                      title: Text('লগআউট', style: TextStyle(color: cs.error)),
                      onTap: () => _logout(context),
                    ),
                  ],
                ),
              ],
              // লিপিঘরের লাইসেন্সে ওয়েবফন্ট ব্যবহারে ব্যাকলিংক বাধ্যতামূলক।
              if (kIsWeb) ...[
                const SizedBox(height: Space.x2l),
                Center(
                  child: TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse('https://lipighor.com'),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: const Text(
                      'ওয়েবফন্ট — lipighor.com',
                      style: TextStyle(fontSize: FontSize.small),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('লগআউট করবেন?'),
        content: const Text('এই ফোনের খাতার ডাটা মুছবে না।'),
        actions: [
          DialogButtons(
            children: [
              FilledButton(
                style: dangerButtonStyle(ctx),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('লগআউট'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('না'),
              ),
            ],
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await AuthService.instance.logout();
  }

  void _editProfile(BuildContext context, Account acc) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => EditProfileSheet(acc),
    );
  }

  void _changePin(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const ChangePinSheet(),
    );
  }
}
