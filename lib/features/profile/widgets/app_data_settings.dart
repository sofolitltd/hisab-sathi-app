import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/app_lock/app_lock.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/export/export_service.dart';
import 'package:hisab_sathi/features/profile/danger_confirm_dialog.dart';
import 'package:hisab_sathi/features/update/update_dialog.dart';
import 'package:hisab_sathi/features/update/update_service.dart';

/// প্রোফাইলের নিচের অংশ: অ্যাপ লক, এক্সপোর্ট, আপডেট, আর ডাটা মোছা/অ্যাকাউন্ট ডিলিট।
class AppDataSettings extends StatelessWidget {
  const AppDataSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final lock = AppLock.instance;
    final loggedIn = AuthService.instance.loggedIn;
    final error = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionCard(
          title: 'অ্যাপ ও নিরাপত্তা',
          children: [
            if (lock.available)
              ListenableBuilder(
                listenable: lock,
                builder: (context, _) => SwitchListTile(
                  secondary: const Icon(AppIcons.appLock),
                  title: const Text('অ্যাপ লক'),
                  subtitle: const Text('খুলতে আঙুলের ছাপ বা ফোনের লক লাগবে'),
                  value: lock.enabled,
                  onChanged: (on) async {
                    final err = await lock.setEnabled(on);
                    if (context.mounted) {
                      toast(
                        context,
                        err ??
                            (on
                                ? 'অ্যাপ লক চালু হয়েছে'
                                : 'অ্যাপ লক বন্ধ হয়েছে'),
                      );
                    }
                  },
                ),
              ),
            ListTile(
              leading: const Icon(AppIcons.export),
              title: const Text('সব হিসাব এক্সপোর্ট'),
              subtitle: const Text(
                'Excel / Google Sheets-এ খোলা যায় এমন ফাইল (CSV)',
              ),
              trailing: const Icon(AppIcons.chevronRight),
              onTap: () => _export(context),
            ),
            if (UpdateService.supported)
              FutureBuilder(
                future: UpdateService.currentVersion(),
                builder: (context, v) => ListTile(
                  leading: const Icon(AppIcons.update),
                  title: const Text('আপডেট দেখুন'),
                  subtitle: Text(
                    v.hasData ? 'এখনকার ভার্সন ${bn(v.data!)}' : '',
                  ),
                  trailing: const Icon(AppIcons.chevronRight),
                  onTap: () => checkForUpdateManually(context),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.lg),
        SectionCard(
          title: 'ডাটা মুছুন',
          children: [
            ListTile(
              leading: Icon(AppIcons.wipe, color: error),
              title: Text(
                'সব হিসাব মুছে ফেলুন',
                style: TextStyle(color: error),
              ),
              subtitle: Text(
                loggedIn
                    ? 'অ্যাকাউন্ট থাকবে, এই ফোন আর অনলাইন ব্যাকআপ থেকে সব হিসাব মুছবে'
                    : 'এই ফোনের সব হিসাব মুছবে',
              ),
              onTap: () => _wipe(context, loggedIn),
            ),
            if (loggedIn)
              ListTile(
                leading: Icon(AppIcons.deleteAccount, color: error),
                title: Text('অ্যাকাউন্ট ডিলিট', style: TextStyle(color: error)),
                subtitle: const Text('অ্যাকাউন্ট আর সব হিসাব চিরতরে মুছে যাবে'),
                onTap: () => _deleteAccount(context),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context) async {
    try {
      if (!await ExportService.shareAll() && context.mounted) {
        toast(context, 'এক্সপোর্ট করার মতো কোনো হিসাব নেই');
      }
    } catch (_) {
      if (context.mounted) toast(context, 'এক্সপোর্ট করা যায়নি');
    }
  }

  Future<void> _wipe(BuildContext context, bool loggedIn) async {
    final n = await Store.instance.recordCount();
    if (!context.mounted) return;
    if (n == 0) {
      toast(context, 'মোছার মতো কোনো হিসাব নেই');
      return;
    }
    final ok = await showDangerConfirm(
      context,
      title: 'সব হিসাব মুছবেন?',
      points: [
        'মোট ${bn(n)}টা হিসাব — সব ব্যক্তি, লেনদেন, আয়-ব্যয়, প্রোডাক্ট ও ছবি',
        if (loggedIn) 'অনলাইন ব্যাকআপ আর একই অ্যাকাউন্টের অন্য ফোন থেকেও',
        if (loggedIn) 'অ্যাকাউন্ট ও PIN আগের মতোই থাকবে',
      ],
      word: 'মুছুন',
      action: 'সব মুছুন',
      needPin: loggedIn,
      onConfirm: (pin) => AuthService.instance.wipeData(pin: pin),
    );
    if (ok && context.mounted) toast(context, 'সব হিসাব মুছে ফেলা হয়েছে');
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final phone = AuthService.instance.account?.phone ?? '';
    final ok = await showDangerConfirm(
      context,
      title: 'অ্যাকাউন্ট ডিলিট করবেন?',
      points: [
        '${bn(phone)} নম্বরের অ্যাকাউন্ট',
        'অনলাইন ব্যাকআপ আর এই ফোনের সব হিসাব',
        'পরে এই নম্বরে চাইলে নতুন করে অ্যাকাউন্ট খোলা যাবে',
      ],
      word: 'ডিলিট',
      action: 'ডিলিট করুন',
      needPin: true,
      onConfirm: AuthService.instance.deleteAccount,
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    toast(context, 'অ্যাকাউন্ট ডিলিট হয়েছে');
  }
}
