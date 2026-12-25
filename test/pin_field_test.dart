import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:hisab_sathi/core/widgets/pin_field.dart';

void main() {
  const f = PinDigitsFormatter(5);
  String type(String s) => f
      .formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: s,
          selection: TextSelection.collapsed(offset: s.length),
        ),
      )
      .text;

  test('বাংলা সংখ্যা ইংরেজিতে বদলায়', () => expect(type('১২৩৪৫'), '12345'));
  test('মিশিয়ে লিখলেও ঠিক থাকে', () => expect(type('১2৩4৫'), '12345'));
  test('অক্ষর বাদ, ৫টির বেশি না', () => expect(type('a১২-৩৪৫৬৭'), '12345'));
}
