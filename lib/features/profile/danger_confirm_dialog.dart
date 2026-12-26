import 'package:material_ui/material_ui.dart';

import 'package:hisab_sathi/core/design/app_icons.dart';
import 'package:hisab_sathi/core/design/tokens.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/widgets/pin_field.dart';
import 'package:hisab_sathi/features/export/export_service.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// ফেরত আনা যায় না এমন কাজের (সব হিসাব মোছা, অ্যাকাউন্ট ডিলিট) আগে কড়া
/// নিশ্চিতকরণ: কী কী যাবে তা দেখায়, একটা শব্দ নিজে লিখতে হয়, আর [needPin]
/// হলে PIN। [onConfirm] এখানেই চলে, তাই ভুল PIN-এর বার্তা ডায়ালগেই দেখা যায়।
/// সফল হলে true।
Future<bool> showDangerConfirm(
  BuildContext context, {
  required String title,
  required List<String> points,
  required String word,
  required String action,
  required bool needPin,
  required Future<String?> Function(String pin) onConfirm,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DangerDialog(
        title: title,
        points: points,
        word: word,
        action: action,
        needPin: needPin,
        onConfirm: onConfirm,
      ),
    ) ??
    false;

class _DangerDialog extends StatefulWidget {
  const _DangerDialog({
    required this.title,
    required this.points,
    required this.word,
    required this.action,
    required this.needPin,
    required this.onConfirm,
  });

  final String title;
  final List<String> points;
  final String word;
  final String action;
  final bool needPin;
  final Future<String?> Function(String pin) onConfirm;

  @override
  State<_DangerDialog> createState() => _DangerDialogState();
}

class _DangerDialogState extends State<_DangerDialog> {
  final _word = TextEditingController();
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _word.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  bool get _ready =>
      _word.text.trim() == widget.word &&
      (!widget.needPin || _pin.text.length == PinField.pinLength);

  Future<void> _go() async {
    if (_busy || !_ready) return;
    setState(() {
      _busy = true;
      _err = null;
    });
    final err = await widget.onConfirm(_pin.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _err = err;
      _pin.clear();
    });
  }

  Future<void> _export() async {
    try {
      if (!await ExportService.shareAll() && mounted) {
        toast(context, 'এক্সপোর্ট করার মতো কোনো হিসাব নেই');
      }
    } catch (_) {
      if (mounted) toast(context, 'এক্সপোর্ট করা যায়নি');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return AlertDialog(
      icon: Icon(AppIcons.error, color: cs.error),
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in widget.points)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: Text('• $p'),
              ),
            const SizedBox(height: Space.sm),
            Text(
              'এটা আর ফেরত আনা যাবে না।',
              style: t.bodyMedium?.copyWith(
                color: cs.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy ? null : _export,
                icon: const Icon(AppIcons.export),
                label: const Text('আগে সব হিসাবের কপি রাখুন (এক্সপোর্ট)'),
              ),
            ),
            const SizedBox(height: Space.sm),
            TextField(
              controller: _word,
              enabled: !_busy,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'নিশ্চিত করতে লিখুন: ${widget.word}',
              ),
            ),
            if (widget.needPin) ...[
              const SizedBox(height: Space.md),
              PinField(
                label: 'আপনার PIN',
                controller: _pin,
                focusNode: _pinFocus,
                onChanged: () => setState(() {}),
                onCompleted: _go,
              ),
            ],
            if (_err != null) ...[
              const SizedBox(height: Space.md),
              Text(_err!, style: TextStyle(color: cs.error)),
            ],
          ],
        ),
      ),
      actions: [
        DialogButtons(
          children: [
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: cs.error),
              onPressed: _busy || !_ready ? null : _go,
              child: _busy
                  ? const SizedBox.square(
                      dimension: Space.xl,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.action),
            ),
            OutlinedButton(
              onPressed: _busy ? null : () => Navigator.pop(context, false),
              child: const Text('না'),
            ),
          ],
        ),
      ],
    );
  }
}
