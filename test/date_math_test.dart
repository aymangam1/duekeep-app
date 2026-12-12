import 'package:duekeep/logic/date_math.dart';
import 'package:duekeep/models/records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('days remaining ignores the clock', () {
    expect(
      daysRemaining(DateTime(2026, 12, 21), DateTime(2026, 12, 11, 23, 30)),
      10,
    );
    expect(daysRemaining(DateTime(2026, 12, 11, 1), DateTime(2026, 12, 11, 22)), 0);
    expect(daysRemaining(DateTime(2026, 12, 10), DateTime(2026, 12, 11)), -1);
  });

  test('month addition clamps to the last day', () {
    expect(addMonths(DateTime(2026, 1, 31), 1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2024, 1, 31), 1), DateTime(2024, 2, 29));
    expect(addMonths(DateTime(2026, 12, 15), 1), DateTime(2027, 1, 15));
    expect(addMonths(DateTime(2024, 2, 29), 12), DateTime(2025, 2, 28));
    expect(addMonths(DateTime(2026, 3, 31), -1), DateTime(2026, 2, 28));
    expect(addMonths(DateTime(2026, 1, 31), -1), DateTime(2025, 12, 31));
  });

  test('cycles and the usage window', () {
    final renewal = DateTime(2027, 1, 22);
    expect(addCycle(renewal, BillingCycle.yearly), DateTime(2028, 1, 22));
    expect(addCycle(renewal, BillingCycle.monthly), DateTime(2027, 2, 22));
    expect(addCycle(renewal, BillingCycle.weekly), DateTime(2027, 1, 29));
    expect(
      addCycle(renewal, BillingCycle.custom, customDays: 10),
      DateTime(2027, 2, 1),
    );
    expect(addCycle(renewal, BillingCycle.oneTime), renewal);

    expect(cycleStart(renewal, BillingCycle.yearly), DateTime(2026, 1, 22));
    expect(cycleStart(renewal, BillingCycle.monthly), DateTime(2026, 12, 22));
    expect(
      cycleStart(DateTime(2026, 3, 31), BillingCycle.monthly),
      DateTime(2026, 2, 28),
    );
    expect(cycleStart(renewal, BillingCycle.oneTime), DateTime(2026, 12, 23));
  });
}
