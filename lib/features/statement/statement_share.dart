import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:hisab_sathi/core/database/store.dart';
import 'package:hisab_sathi/core/ledger.dart';
import 'package:hisab_sathi/core/models/models.dart';
import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/features/statement/statement_image.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';

/// কাস্টমারের হিসাবের ছবি বানিয়ে আগে দেখায়, তারপর শেয়ার (WhatsApp ইত্যাদি)।
Future<void> shareStatement(BuildContext context, Customer c) async {
  final entries = await Store.instance.entriesOf(c.id);
  final png = await renderStatement(c, entries);
  if (!context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _StatementPreview(customer: c, png: png),
    ),
  );
}

class _StatementPreview extends StatefulWidget {
  const _StatementPreview({required this.customer, required this.png});
  final Customer customer;
  final Uint8List png;

  @override
  State<_StatementPreview> createState() => _StatementPreviewState();
}

class _StatementPreviewState extends State<_StatementPreview> {
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final c = widget.customer;
      final name = 'hisab_${c.id}.png';
      final XFile image;
      if (kIsWeb) {
        // ব্রাউজারে ফাইল লেখার জায়গা নেই — ছবি সরাসরি শেয়ারে যায়
        // (iPhone-এ শেয়ার শিট, কম্পিউটারে ডাউনলোড)।
        image = XFile.fromData(widget.png, name: name, mimeType: 'image/png');
      } else {
        final file = File(p.join((await getTemporaryDirectory()).path, name));
        await file.writeAsBytes(widget.png);
        image = XFile(file.path, mimeType: 'image/png');
      }
      // মেসেজটা অন্যজন পড়বে, তাই তার দিক থেকে লেখা
      final text = !c.hasDue
          ? '${c.name}, আপনার হিসাবের বিবরণ।'
          : c.direction == Ledger.pabo
          ? '${c.name}, আপনার কাছে আমার পাওনা ${taka(c.balance)}। বিস্তারিত ছবিতে।'
          : '${c.name}, আমার কাছে আপনি পাবেন ${taka(c.balance)}। বিস্তারিত ছবিতে।';
      await SharePlus.instance.share(
        ShareParams(files: [image], fileNameOverrides: [name], text: text),
      );
    } catch (_) {
      if (mounted) toast(context, 'শেয়ার করা যায়নি');
    }
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('হিসাবের ছবি')),
      body: InteractiveViewer(
        maxScale: 4,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Material(
            elevation: 2,
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: Image.memory(widget.png),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _sharing ? null : _share,
            icon: const Icon(AppIcons.share),
            label: const Text('শেয়ার করুন'),
          ),
        ),
      ),
    );
  }
}
