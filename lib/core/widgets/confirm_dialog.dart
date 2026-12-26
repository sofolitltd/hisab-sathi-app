import 'package:material_ui/material_ui.dart';
import 'package:hisab_sathi/core/design/components.dart';

/// মোছার আগে "না / মুছুন" নিশ্চিতকরণ। হ্যাঁ বললে true।
Future<bool> confirmDelete(
  BuildContext context,
  String title,
  String body,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          DialogButtons(
            children: [
              FilledButton(
                style: dangerButtonStyle(ctx),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('মুছুন'),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('না'),
              ),
            ],
          ),
        ],
      ),
    ) ??
    false;
