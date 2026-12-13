import 'package:flutter_test/flutter_test.dart';
import 'package:matchmate_admin/features/announcements/presentation/widgets/release_update_dialog.dart';

void main() {
  test('a required release leaves no older build supported', () {
    expect(minSupportedFor(latest: 30, required: true, current: 5), 30);
  });

  test('an optional release still forces builds 10 or more behind', () {
    // 21 is 9 behind 30 and may skip; 20 is 10 behind and may not.
    expect(minSupportedFor(latest: 30, required: false, current: 5), 21);
  });

  test('an earlier required release keeps counting', () {
    expect(minSupportedFor(latest: 30, required: false, current: 28), 28);
    // Re-releasing the same build as optional lifts the block.
    expect(minSupportedFor(latest: 30, required: false, current: 30), 21);
  });
}
