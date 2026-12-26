import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/notifications/notifier.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/entries/due_reminder.dart';
import 'package:hisab_sathi/core/design/components.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';

/// রিমাইন্ডার ও রোজকার নোটিফিকেশনের সেটিংস।
class NotificationSettings extends StatelessWidget {
  const NotificationSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // সময়টা ডানে দেখাই — সাবটাইটেলের আলাদা লাইন লাগে না।
    Widget time(TimeOfDay t, {bool enabled = true}) => Text(
      fmtTime(t.hour, t.minute),
      style: TextStyle(
        color: enabled ? cs.primary : cs.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    );
    return SectionCard(
      title: 'নোটিফিকেশন',
      children: [
        ValueListenableBuilder(
          valueListenable: Notifier.exactAllowed,
          builder: (context, exact, _) => ListTile(
            leading: Icon(
              exact ? AppIcons.alarm : AppIcons.alarmOff,
              color: exact ? null : cs.error,
            ),
            title: const Text('ঠিক সময়ে রিমাইন্ডার'),
            subtitle: Text(exact ? 'চালু' : 'বন্ধ — দেরিতে আসতে পারে'),
            trailing: exact
                ? const Icon(AppIcons.selected)
                : const Text('চালু করুন'),
            onTap: exact ? null : Notifier.requestExact,
          ),
        ),
        ValueListenableBuilder(
          valueListenable: DailyNotifier.summaryTime,
          builder: (context, t, _) => ListTile(
            leading: const Icon(AppIcons.morning),
            title: const Text('সকালের সারাংশ'),
            trailing: time(t),
            onTap: () async {
              final picked = await pickReminderTime(context, t);
              if (picked == null) return;
              await Notifier.requestPermission();
              await DailyNotifier.setSummaryTime(picked);
              await Store.instance.scheduleDaily();
            },
          ),
        ),
        // সুইচ আর সময় এক সারিতে: সুইচে চালু/বন্ধ, সারি চাপলে সময় বদল।
        ValueListenableBuilder(
          valueListenable: DailyNotifier.recapOn,
          builder: (context, on, _) => ValueListenableBuilder(
            valueListenable: DailyNotifier.recapTime,
            builder: (context, t, _) => ListTile(
              leading: const Icon(AppIcons.night),
              title: const Text('দিনের শেষের হিসাব'),
              subtitle: Text(
                on
                    ? 'না লিখলে মনে করাবে · ${fmtTime(t.hour, t.minute)}'
                    : 'বন্ধ',
              ),
              trailing: Switch(
                value: on,
                onChanged: (v) async {
                  if (v) await Notifier.requestPermission();
                  await DailyNotifier.setRecap(on: v);
                  await Store.instance.scheduleDaily();
                },
              ),
              onTap: () async {
                if (!on) {
                  await Notifier.requestPermission();
                  await DailyNotifier.setRecap(on: true);
                  await Store.instance.scheduleDaily();
                  return;
                }
                final picked = await pickReminderTime(context, t);
                if (picked == null) return;
                await DailyNotifier.setRecap(time: picked);
                await Store.instance.scheduleDaily();
              },
            ),
          ),
        ),
      ],
    );
  }
}
