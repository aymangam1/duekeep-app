import '../models/records.dart';

/// Recurring amount expressed as a monthly cost.
///
/// Weekly uses 52 weeks in a year. Custom cycles use a 30-day month.
/// One-time charges are excluded from recurring totals.
double monthlyEquivalent(
  double amount,
  BillingCycle cycle, {
  int? customDays,
}) {
  return switch (cycle) {
    BillingCycle.monthly => amount,
    BillingCycle.yearly => amount / 12,
    BillingCycle.weekly => amount * 52 / 12,
    BillingCycle.custom =>
      amount * 30 / ((customDays == null || customDays <= 0) ? 30 : customDays),
    BillingCycle.oneTime => 0,
  };
}

double yearlyEquivalent(double amount, BillingCycle cycle, {int? customDays}) {
  return monthlyEquivalent(amount, cycle, customDays: customDays) * 12;
}

class CurrencyTotal {
  const CurrencyTotal({
    required this.currency,
    required this.monthly,
    required this.yearly,
  });

  final String currency;
  final double monthly;
  final double yearly;
}

class PricedItem {
  const PricedItem({
    required this.amount,
    required this.currency,
    required this.cycle,
    this.customDays,
  });

  final double amount;
  final String currency;
  final BillingCycle cycle;
  final int? customDays;
}

List<CurrencyTotal> totalsByCurrency(List<PricedItem> items) {
  final monthly = <String, double>{};
  for (final item in items) {
    final code = item.currency.trim().toUpperCase();
    if (code.isEmpty) continue;
    final add = monthlyEquivalent(
      item.amount,
      item.cycle,
      customDays: item.customDays,
    );
    if (add == 0) continue;
    monthly[code] = (monthly[code] ?? 0) + add;
  }
  final codes = monthly.keys.toList()
    ..sort((a, b) {
      const preferred = ['EGP', 'USD'];
      final ai = preferred.indexOf(a);
      final bi = preferred.indexOf(b);
      if (ai != -1 || bi != -1) {
        if (ai == -1) return 1;
        if (bi == -1) return -1;
        return ai.compareTo(bi);
      }
      return a.compareTo(b);
    });
  return [
    for (final code in codes)
      CurrencyTotal(
        currency: code,
        monthly: monthly[code]!,
        yearly: monthly[code]! * 12,
      ),
  ];
}
