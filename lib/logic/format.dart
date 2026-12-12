import '../models/records.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String shortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

String shortDateTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '${shortDate(date)}, $hour:$minute';
}

String daysLabel(int days) {
  if (days == 0) return 'Today';
  if (days == 1) return '1 day left';
  if (days > 1) return '$days days left';
  if (days == -1) return '1 day overdue';
  return '${-days} days overdue';
}

String money(double amount, String currency) {
  final negative = amount < 0;
  final value = amount.abs();
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(2);
  return negative ? '-$text $currency' : '$text $currency';
}

String priceLabel(double amount, String currency) {
  if (amount == 0) return 'Price not set';
  return money(amount, currency);
}

String perCycle(BillingCycle cycle, int? customDays) {
  return switch (cycle) {
    BillingCycle.monthly => 'month',
    BillingCycle.yearly => 'year',
    BillingCycle.weekly => 'week',
    BillingCycle.oneTime => 'once',
    BillingCycle.custom => '${customDays ?? 0} days',
  };
}

String dataSize(double megabytes) {
  if (megabytes >= 1024) {
    final gigabytes = megabytes / 1024;
    final text = gigabytes >= 10
        ? gigabytes.toStringAsFixed(0)
        : gigabytes.toStringAsFixed(1);
    return '$text GB';
  }
  final text = megabytes >= 10
      ? megabytes.toStringAsFixed(0)
      : megabytes.toStringAsFixed(1);
  return '$text MB';
}

String trimNumber(double value) {
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  var text = value.toStringAsFixed(2);
  while (text.contains('.') && text.endsWith('0')) {
    text = text.substring(0, text.length - 1);
  }
  if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  return text;
}
