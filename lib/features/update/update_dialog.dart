import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:ota_update/ota_update.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/update/update_service.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// অ্যাপ খোলার পরে চুপচাপ আপডেট দেখে; নতুন থাকলে ডায়ালগ দেখায়।
class UpdateChecker extends StatefulWidget {
  const UpdateChecker({super.key, required this.child});
  final Widget child;

  @override
  State<UpdateChecker> createState() => _UpdateCheckerState();
}

class _UpdateCheckerState extends State<UpdateChecker> {
  @override
  void initState() {
    super.initState();
    // প্রথম পাতা আঁকার কিছু পরে, যাতে অ্যাপ খোলা ধীর না হয়।
    Timer(const Duration(seconds: 3), () async {
      final u = await UpdateService.check();
      if (u != null && mounted) await showUpdateDialog(context, u);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// প্রোফাইলের "আপডেট দেখুন" থেকে।
Future<void> checkForUpdateManually(BuildContext context) async {
  toast(context, 'নতুন ভার্সন খোঁজা হচ্ছে…');
  try {
    final u = await UpdateService.check(force: true);
    if (!context.mounted) return;
    if (u == null) {
      toast(context, 'আপনার অ্যাপটাই সর্বশেষ ভার্সন');
    } else {
      await showUpdateDialog(context, u);
    }
  } catch (_) {
    if (context.mounted) toast(context, 'খোঁজা যায়নি। ইন্টারনেট দেখুন');
  }
}

Future<void> showUpdateDialog(BuildContext context, AppUpdate u) => showDialog(
  context: context,
  barrierDismissible: false,
  builder: (_) => _UpdateDialog(u),
);

class _UpdateDialog extends StatefulWidget {
  const _UpdateDialog(this.update);
  final AppUpdate update;

  @override
  State<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<_UpdateDialog> {
  StreamSubscription<OtaEvent>? _sub;
  bool _running = false;
  double? _progress;
  String? _status;
  String? _error;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _error = null;
      _progress = 0;
      _status = 'নামানো হচ্ছে…';
    });
    _sub?.cancel();
    _sub = UpdateService.install(widget.update).listen(
      (e) {
        if (!mounted) return;
        setState(() {
          switch (e.status) {
            case OtaStatus.DOWNLOADING:
              final p = double.tryParse(e.value ?? '');
              _progress = p == null ? null : p / 100;
              _status = p == null
                  ? 'নামানো হচ্ছে…'
                  : 'নামানো হচ্ছে… ${bn(p.round())}%';
            case OtaStatus.INSTALLING:
            case OtaStatus.INSTALLATION_DONE:
              _running = false;
              _progress = 1;
              _status = 'ইন্সটলের পাতায় "ইন্সটল / আপডেট" চাপুন';
            case OtaStatus.PERMISSION_NOT_GRANTED_ERROR:
              _fail(
                'ইন্সটলের অনুমতি নেই। সেটিংসে "হিসাব সাথী"-কে "অজানা অ্যাপ ইন্সটল" '
                'করার অনুমতি দিয়ে আবার চেষ্টা করুন',
              );
            case OtaStatus.CHECKSUM_ERROR:
              _fail('ফাইল ঠিকমতো নামেনি। আবার চেষ্টা করুন');
            case OtaStatus.ALREADY_RUNNING_ERROR:
              _status = 'আগেই নামানো চলছে…';
            case OtaStatus.CANCELED:
              _fail('বাতিল হয়েছে');
            default:
              _fail('নামানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন');
          }
        });
      },
      onError: (_) {
        if (mounted) {
          setState(
            () => _fail('নামানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন'),
          );
        }
      },
    );
  }

  void _fail(String msg) {
    _running = false;
    _progress = null;
    _status = null;
    _error = msg;
  }

  Future<void> _browser() => launchUrl(
    Uri.parse(widget.update.apkUrl),
    mode: LaunchMode.externalApplication,
  );

  @override
  Widget build(BuildContext context) {
    final u = widget.update;
    final cs = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: const Icon(AppIcons.update),
      title: Text('নতুন ভার্সন ${bn(u.version)} এসেছে'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (u.notes.isNotEmpty) Text(u.notes),
            if (_status != null) ...[
              const SizedBox(height: Space.lg),
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: Space.sm),
              Text(_status!),
            ],
            if (_error != null) ...[
              const SizedBox(height: Space.lg),
              Text(_error!, style: TextStyle(color: cs.error)),
            ],
          ],
        ),
      ),
      actions: [
        DialogButtons(
          children: [
            FilledButton.icon(
              onPressed: _running ? null : _start,
              icon: const Icon(AppIcons.download),
              label: Text(_error == null ? 'আপডেট করুন' : 'আবার চেষ্টা'),
            ),
            if (_error != null)
              OutlinedButton(
                onPressed: _browser,
                child: const Text('ব্রাউজারে নামান'),
              ),
            OutlinedButton(
              onPressed: () {
                _sub?.cancel();
                if (_running) OtaUpdate().cancel();
                Navigator.pop(context);
              },
              child: Text(_running ? 'বাতিল' : 'পরে'),
            ),
          ],
        ),
      ],
    );
  }
}
