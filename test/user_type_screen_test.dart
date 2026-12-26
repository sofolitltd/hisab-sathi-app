import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:hisab_sathi/core/user_type.dart';
import 'package:hisab_sathi/features/onboarding/user_type_screen.dart';

/// "আপনি কে?" পাতায় যে কার্ডে চাপ, ঠিক সেই ধরনটাই সেভ হয়।
void main() {
  for (final type in UserType.values) {
    testWidgets('${type.name} কার্ডে চাপলে ${type.name} সেভ হয়', (t) async {
      SharedPreferences.setMockInitialValues({'user_type:guest': 'student'});
      await UserTypeService.instance.init(null);
      await t.pumpWidget(const MaterialApp(home: UserTypeScreen()));
      await t.tap(find.text(type.label));
      await t.pumpAndSettle();
      expect(UserTypeService.instance.current, type);
    });
  }
}
