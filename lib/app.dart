import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/l10n.dart';
import 'package:hisab_sathi/core/text_size.dart';
import 'package:hisab_sathi/core/theme/theme.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/app_lock/app_lock_gate.dart';
import 'package:hisab_sathi/features/home/shell.dart';
import 'package:hisab_sathi/features/onboarding/user_type_screen.dart';
import 'package:hisab_sathi/features/update/update_dialog.dart';

/// অ্যাপের মূল উইজেট — থিম, ভাষা, আর ফিরে এলে সিঙ্ক।
class HisabSathiApp extends StatefulWidget {
  const HisabSathiApp({super.key});

  @override
  State<HisabSathiApp> createState() => _HisabSathiAppState();
}

class _HisabSathiAppState extends State<HisabSathiApp> {
  // অ্যাপে ফিরে এলে সিঙ্ক এখন SyncService নিজেই করে (শেষ সিঙ্ক পুরোনো হলে),
  // তাই এখানে আলাদা করে ডাকা হয় না — নইলে দুবার সিঙ্ক হতো।

  @override
  Widget build(BuildContext context) {
    // থিম আর লেখার আকার প্রোফাইল থেকে বদলালে পুরো অ্যাপ সাথে সাথে বদলায়।
    return ListenableBuilder(
      listenable: TextSizeService.instance,
      builder: (context, _) => MaterialApp(
        themeMode: TextSizeService.instance.themeMode,
        title: 'হিসাব সাথী',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        locale: const Locale('bn'),
        supportedLocales: const [Locale('bn'), Locale('en')],
        localizationsDelegates: appLocalizationsDelegates,
        // ফোনে ২৪ ঘণ্টা চালু থাকলেও অ্যাপে সবসময় AM/PM
        // লেখার আকার: প্রোফাইল থেকে বাছা, নইলে ফোনের সেটিং অনুযায়ী।
        builder: (context, child) => ListenableBuilder(
          listenable: TextSizeService.instance,
          builder: (context, _) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                alwaysUse24HourFormat: false,
                textScaler: TextSizeService.instance.scaler(mq.textScaler),
              ),
              child: AppLockGate(child: child!),
            );
          },
        ),
        // লগইন বাধ্যতামূলক না — সরাসরি খাতায় ঢোকা যায়, লগইন/ব্যাকআপ প্রোফাইল
        // থেকে পরে ইচ্ছামতো করা যায় (AuthService এখনো দরকার: init() লোকাল
        // PIN/প্রোফাইল পুনরুদ্ধার করে, auto-reconnect sync-এর জন্য)।
        // প্রথমবার (বা নতুন অ্যাকাউন্টে) "আপনি কে?" জিজ্ঞেস করে তারপর খাতা।
        // ধরন বদলালে Shell নতুন করে বানানো হয়, যাতে ট্যাবগুলো মিলে যায়।
        home: ListenableBuilder(
          listenable: UserTypeService.instance,
          builder: (context, _) {
            final type = UserTypeService.instance.current;
            return type == null
                ? const UserTypeScreen()
                : UpdateChecker(child: Shell(key: ValueKey(type)));
          },
        ),
      ),
    );
  }
}
