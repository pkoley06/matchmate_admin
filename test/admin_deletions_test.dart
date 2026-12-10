import 'package:flutter_test/flutter_test.dart';
import 'package:matchmate_admin/features/deletions/data/admin_deletions_api.dart';

void main() {
  test('days remaining counts down to the purge date', () {
    final now = DateTime.utc(2026, 12, 1, 12);
    String left(Duration d) => PendingDeletion(
      userId: 'u',
      fullName: 'A',
      purgeAt: now.add(d),
    ).remaining(now);

    expect(left(const Duration(days: 12, hours: 3)), '12 days left');
    expect(left(const Duration(days: 1)), '1 day left');
    expect(left(const Duration(hours: 5)), 'Less than a day left');
    expect(left(const Duration(minutes: -1)), 'Grace period over');
  });
}
