import '../models/records.dart';

/// Whole days from [today] to [event]. Negative when [event] is in the past.
///
/// The clock time is ignored so a reminder dated "today" stays today after
/// sunset, including across a daylight-saving change.
int daysRemaining(DateTime event, DateTime today) {
  final start = DateTime(today.year, today.month, today.day);
  final end = DateTime(event.year, event.month, event.day);
  return end.difference(start).inDays;
}

/// Adds calendar months, clamping the day to the last day of the target month.
/// `31 Jan + 1 month` is `28 Feb` (or `29 Feb` in a leap year), not March.
DateTime addMonths(DateTime date, int months) {
  var monthIndex = date.month - 1 + months;
  var year = date.year;
  if (monthIndex >= 0) {
    year += monthIndex ~/ 12;
    monthIndex = monthIndex % 12;
  } else {
    final yearsBack = ((-monthIndex) + 11) ~/ 12;
    year -= yearsBack;
    monthIndex += yearsBack * 12;
  }
  final month = monthIndex + 1;
  final lastDay = DateTime(year, month + 1, 0).day;
  final day = date.day > lastDay ? lastDay : date.day;
  return DateTime(year, month, day);
}

DateTime _shiftDays(DateTime date, int days) {
  return DateTime(date.year, date.month, date.day + days);
}

int _customDayCount(int? customDays) {
  if (customDays == null || customDays <= 0) return 30;
  return customDays;
}

DateTime addCycle(DateTime date, BillingCycle cycle, {int? customDays}) {
  return switch (cycle) {
    BillingCycle.monthly => addMonths(date, 1),
    BillingCycle.yearly => addMonths(date, 12),
    BillingCycle.weekly => _shiftDays(date, 7),
    BillingCycle.custom => _shiftDays(date, _customDayCount(customDays)),
    BillingCycle.oneTime => DateTime(date.year, date.month, date.day),
  };
}

/// Start of the billing window that ends on [renewal].
///
/// One-time items have no cycle, so the usage window is the 30 days before
/// the date. That window is only used for the phone's own data counter.
DateTime cycleStart(DateTime renewal, BillingCycle cycle, {int? customDays}) {
  return switch (cycle) {
    BillingCycle.monthly => addMonths(renewal, -1),
    BillingCycle.yearly => addMonths(renewal, -12),
    BillingCycle.weekly => _shiftDays(renewal, -7),
    BillingCycle.custom => _shiftDays(renewal, -_customDayCount(customDays)),
    BillingCycle.oneTime => _shiftDays(renewal, -30),
  };
}
