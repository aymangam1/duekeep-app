import 'package:duekeep/logic/spend.dart';
import 'package:duekeep/models/records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthly equivalent by cycle', () {
    expect(monthlyEquivalent(100, BillingCycle.monthly), 100);
    expect(monthlyEquivalent(120, BillingCycle.yearly), 10);
    expect(monthlyEquivalent(10, BillingCycle.weekly), closeTo(10 * 52 / 12, 0.001));
    expect(monthlyEquivalent(30, BillingCycle.custom, customDays: 30), 30);
    expect(monthlyEquivalent(30, BillingCycle.custom, customDays: 15), 60);
    expect(monthlyEquivalent(500, BillingCycle.oneTime), 0);
    expect(yearlyEquivalent(10, BillingCycle.monthly), 120);
  });

  test('totals stay in each currency and skip one-time charges', () {
    final totals = totalsByCurrency(const [
      PricedItem(amount: 100, currency: 'egp', cycle: BillingCycle.monthly),
      PricedItem(amount: 10, currency: 'EGP', cycle: BillingCycle.weekly),
      PricedItem(amount: 120, currency: 'USD', cycle: BillingCycle.yearly),
      PricedItem(amount: 500, currency: 'EGP', cycle: BillingCycle.oneTime),
      PricedItem(amount: 30, currency: 'EUR', cycle: BillingCycle.custom, customDays: 30),
    ]);
    expect(totals.map((item) => item.currency).toList(), ['EGP', 'USD', 'EUR']);
    final egp = totals.first;
    expect(egp.monthly, closeTo(100 + 10 * 52 / 12, 0.001));
    expect(egp.yearly, closeTo(egp.monthly * 12, 0.001));
    expect(totals[1].monthly, 10);
    expect(totals[2].monthly, 30);
  });
}
