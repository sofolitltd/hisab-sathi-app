import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hisab_sathi/app.dart';
import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/notifications/notifier.dart';
import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/app_lock/app_lock.dart';
import 'package:hisab_sathi/features/auth/auth_service.dart';
import 'package:hisab_sathi/features/sync/sync_service.dart';
import 'package:hisab_sathi/core/text_size.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('bn');
  await Notifier.init();
  // কোন অ্যাকাউন্টের ডাটাবেস খুলবে তা জানতে আগে লগইন অবস্থা পড়া হয়।
  final auth = AuthService.instance;
  await auth.init();
  final prefs = await SharedPreferences.getInstance();
  final syncPhone = prefs.getString('sync_phone');
  // পুরোনো ভার্সনে শুধু সিঙ্ক চালু, অ্যাপে লগইন নেই — এমনটা হতে পারত।
  final phone =
      auth.account?.phone ??
      (prefs.getString('sync_token') == null ? null : syncPhone);
  await UserTypeService.instance.init(phone);
  await Store.instance.init(
    phone: phone,
    previousPhone: auth.lastPhone.isEmpty ? syncPhone : auth.lastPhone,
  );
  Notifier.onExactGranted = Store.instance.rescheduleAll;
  await SyncService.instance.init();
  await AppLock.instance.init();
  await TextSizeService.instance.init();
  runApp(const HisabSathiApp());
}
