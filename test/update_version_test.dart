import 'package:flutter_test/flutter_test.dart';

import 'package:hisab_sathi/features/update/update_service.dart';

void main() {
  test('নতুন ভার্সন চেনা', () {
    expect(UpdateService.isNewer('1.2.3', '1.2.2'), isTrue);
    expect(UpdateService.isNewer('1.10.0', '1.9.9'), isTrue);
    expect(UpdateService.isNewer('2.0', '1.9.9'), isTrue);
    expect(UpdateService.isNewer('1.2.2', '1.2.2'), isFalse);
    expect(UpdateService.isNewer('1.2.1', '1.2.2'), isFalse);
    expect(UpdateService.isNewer('1.2.2+10', '1.2.2'), isFalse);
  });
}
