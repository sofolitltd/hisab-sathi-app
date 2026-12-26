import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:hisab_sathi/core/utils/utils.dart';
import 'package:hisab_sathi/core/design/app_icons.dart';

/// ৫ ডিজিটের PIN-এর সাধারণ ইনপুট ফিল্ড: সংখ্যার কীপ্যাড খোলে,
/// শুধু ডিজিট নেয়, আর ৫টির বেশি লেখা যায় না। [onCompleted] ৫টি পূর্ণ হলে চলে।
class PinField extends StatefulWidget {
  const PinField({
    super.key,
    required this.controller,
    required this.focusNode,
    this.label = 'PIN',
    this.onChanged,
    this.onCompleted,
    this.textInputAction = TextInputAction.done,
  });

  static const pinLength = 5;

  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final VoidCallback? onChanged;
  final VoidCallback? onCompleted;
  final TextInputAction textInputAction;

  @override
  State<PinField> createState() => _PinFieldState();
}

class _PinFieldState extends State<PinField> {
  bool _hide = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      keyboardType: TextInputType.number,
      textInputAction: widget.textInputAction,
      obscureText: _hide,
      inputFormatters: const [PinDigitsFormatter(PinField.pinLength)],
      onChanged: (v) {
        widget.onChanged?.call();
        if (v.length == PinField.pinLength) widget.onCompleted?.call();
      },
      decoration: InputDecoration(
        labelText: widget.label,
        counterText: '',
        prefixIcon: const Icon(AppIcons.lock),
        suffixIcon: IconButton(
          icon: Icon(_hide ? AppIcons.show : AppIcons.hide),
          onPressed: () => setState(() => _hide = !_hide),
        ),
      ),
    );
  }
}

/// বাংলা কীবোর্ডের সংখ্যা (০-৯) ইংরেজিতে বদলায়, বাকি সব বাদ দেয়, আর [max]-এর
/// বেশি নিতে দেয় না। আগে শুধু 0-9 নেওয়া হতো, তাই বাংলা কীবোর্ডে PIN-এর ঘর
/// ফাঁকা থাকত (লগইন বাটন চালু হতো না), আর মিশিয়ে লিখলে ভুল PIN যেত।
class PinDigitsFormatter extends TextInputFormatter {
  const PinDigitsFormatter(this.max);
  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = toEnDigits(newValue.text).replaceAll(RegExp('[^0-9]'), '');
    if (text.length > max) text = text.substring(0, max);
    if (text == newValue.text) return newValue;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
