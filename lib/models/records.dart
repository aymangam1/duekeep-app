enum Carrier {
  vodafone,
  etisalat,
  we,
  orange;

  String get label => switch (this) {
    Carrier.vodafone => 'Vodafone',
    Carrier.etisalat => 'e&',
    Carrier.we => 'WE',
    Carrier.orange => 'Orange',
  };

  String get longLabel => switch (this) {
    Carrier.vodafone => 'Vodafone',
    Carrier.etisalat => 'e& (Etisalat)',
    Carrier.we => 'WE',
    Carrier.orange => 'Orange',
  };
}

enum SubCategory {
  ai,
  domain,
  hosting,
  other;

  String get label => switch (this) {
    SubCategory.ai => 'AI tools',
    SubCategory.domain => 'Domains',
    SubCategory.hosting => 'Hosting',
    SubCategory.other => 'Other',
  };
}

enum BillingCycle {
  monthly,
  yearly,
  weekly,
  oneTime,
  custom;

  String get label => switch (this) {
    BillingCycle.monthly => 'Monthly',
    BillingCycle.yearly => 'Yearly',
    BillingCycle.weekly => 'Weekly',
    BillingCycle.oneTime => 'One-time',
    BillingCycle.custom => 'Custom',
  };
}

const currencies = ['EGP', 'USD', 'EUR', 'GBP', 'SAR', 'AED'];

String dateOnlyString(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

DateTime parseDateOnly(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) {
    throw FormatException('Expected a date as YYYY-MM-DD, got "$value".');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Invalid date "$value".');
  }
  return date;
}

DateTime? _dateOnlyOrNull(Object? value) {
  if (value == null || value == '') return null;
  if (value is! String) {
    throw FormatException('Expected a date string.');
  }
  return parseDateOnly(value);
}

DateTime? _timestampOrNull(Object? value) {
  if (value == null || value == '') return null;
  if (value is! String) {
    throw FormatException('Expected a timestamp string.');
  }
  return DateTime.parse(value);
}

double? _doubleOrNull(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  throw FormatException('Expected a number.');
}

List<int>? _intListOrNull(Object? value) {
  if (value == null) return null;
  if (value is! List) {
    throw FormatException('Expected a list of days.');
  }
  return [for (final item in value) (item as num).toInt()];
}

T _enumByName<T extends Enum>(List<T> values, Object? raw, String label) {
  if (raw is! String) {
    throw FormatException('Expected a $label name.');
  }
  for (final value in values) {
    if (value.name == raw) return value;
  }
  throw FormatException('Unknown $label "$raw".');
}

class MobileLine {
  const MobileLine({
    required this.id,
    required this.carrier,
    required this.phoneNumber,
    required this.planName,
    required this.renewalDate,
    required this.price,
    required this.currency,
    required this.cycle,
    this.customDays,
    this.balance,
    this.remainingMinutes,
    this.remainingDataMb,
    this.remainingMixes,
    this.dataUsedMb,
    this.lastRefreshedAt,
    this.lastUssdRaw,
    this.lastRefreshError,
    this.notes = '',
    this.reminderDays,
    this.autoRenew = true,
  });

  final String id;
  final Carrier carrier;
  final String phoneNumber;
  final String planName;
  final DateTime renewalDate;
  final double price;
  final String currency;
  final BillingCycle cycle;
  final int? customDays;
  final double? balance;
  final double? remainingMinutes;
  final double? remainingDataMb;
  final double? remainingMixes;
  final double? dataUsedMb;
  final DateTime? lastRefreshedAt;
  final String? lastUssdRaw;
  final String? lastRefreshError;
  final String notes;
  final List<int>? reminderDays;
  final bool autoRenew;

  MobileLine copyWith({
    Carrier? carrier,
    String? phoneNumber,
    String? planName,
    DateTime? renewalDate,
    double? price,
    String? currency,
    BillingCycle? cycle,
    int? customDays,
    bool clearCustomDays = false,
    double? balance,
    double? remainingMinutes,
    double? remainingDataMb,
    double? remainingMixes,
    double? dataUsedMb,
    DateTime? lastRefreshedAt,
    String? lastUssdRaw,
    String? lastRefreshError,
    bool clearRefreshError = false,
    String? notes,
    List<int>? reminderDays,
    bool clearReminderDays = false,
    bool? autoRenew,
  }) {
    return MobileLine(
      id: id,
      carrier: carrier ?? this.carrier,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      planName: planName ?? this.planName,
      renewalDate: renewalDate ?? this.renewalDate,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      cycle: cycle ?? this.cycle,
      customDays: clearCustomDays ? null : (customDays ?? this.customDays),
      balance: balance ?? this.balance,
      remainingMinutes: remainingMinutes ?? this.remainingMinutes,
      remainingDataMb: remainingDataMb ?? this.remainingDataMb,
      remainingMixes: remainingMixes ?? this.remainingMixes,
      dataUsedMb: dataUsedMb ?? this.dataUsedMb,
      lastRefreshedAt: lastRefreshedAt ?? this.lastRefreshedAt,
      lastUssdRaw: lastUssdRaw ?? this.lastUssdRaw,
      lastRefreshError: clearRefreshError
          ? null
          : (lastRefreshError ?? this.lastRefreshError),
      notes: notes ?? this.notes,
      reminderDays: clearReminderDays
          ? null
          : (reminderDays ?? this.reminderDays),
      autoRenew: autoRenew ?? this.autoRenew,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'carrier': carrier.name,
    'phoneNumber': phoneNumber,
    'planName': planName,
    'renewalDate': dateOnlyString(renewalDate),
    'price': price,
    'currency': currency,
    'cycle': cycle.name,
    'customDays': customDays,
    'balance': balance,
    'remainingMinutes': remainingMinutes,
    'remainingDataMb': remainingDataMb,
    'remainingMixes': remainingMixes,
    'dataUsedMb': dataUsedMb,
    'lastRefreshedAt': lastRefreshedAt?.toIso8601String(),
    'lastUssdRaw': lastUssdRaw,
    'lastRefreshError': lastRefreshError,
    'notes': notes,
    'reminderDays': reminderDays,
    'autoRenew': autoRenew,
  };

  factory MobileLine.fromJson(Map<String, Object?> json) {
    return MobileLine(
      id: json['id'] as String,
      carrier: _enumByName(Carrier.values, json['carrier'], 'carrier'),
      phoneNumber: json['phoneNumber'] as String,
      planName: json['planName'] as String? ?? '',
      renewalDate: parseDateOnly(json['renewalDate'] as String),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?) ?? 'EGP',
      cycle: _enumByName(
        BillingCycle.values,
        json['cycle'] ?? 'monthly',
        'billing cycle',
      ),
      customDays: (json['customDays'] as num?)?.toInt(),
      balance: _doubleOrNull(json['balance']),
      remainingMinutes: _doubleOrNull(json['remainingMinutes']),
      remainingDataMb: _doubleOrNull(json['remainingDataMb']),
      remainingMixes: _doubleOrNull(json['remainingMixes']),
      dataUsedMb: _doubleOrNull(json['dataUsedMb']),
      lastRefreshedAt: _timestampOrNull(json['lastRefreshedAt']),
      lastUssdRaw: json['lastUssdRaw'] as String?,
      lastRefreshError: json['lastRefreshError'] as String?,
      notes: json['notes'] as String? ?? '',
      reminderDays: _intListOrNull(json['reminderDays']),
      autoRenew: json['autoRenew'] as bool? ?? true,
    );
  }
}

class TrackedSub {
  const TrackedSub({
    required this.id,
    required this.name,
    required this.category,
    required this.provider,
    required this.account,
    required this.amount,
    required this.currency,
    required this.cycle,
    this.customDays,
    this.startDate,
    required this.nextRenewal,
    this.isTrial = false,
    this.trialEnd,
    this.autoRenew = true,
    this.cancelUrl,
    this.manageUrl,
    this.notes = '',
    this.reminderDays,
  });

  final String id;
  final String name;
  final SubCategory category;
  final String provider;
  final String account;
  final double amount;
  final String currency;
  final BillingCycle cycle;
  final int? customDays;
  final DateTime? startDate;
  final DateTime nextRenewal;
  final bool isTrial;
  final DateTime? trialEnd;
  final bool autoRenew;
  final String? cancelUrl;
  final String? manageUrl;
  final String notes;
  final List<int>? reminderDays;

  TrackedSub copyWith({
    String? name,
    SubCategory? category,
    String? provider,
    String? account,
    double? amount,
    String? currency,
    BillingCycle? cycle,
    int? customDays,
    bool clearCustomDays = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? nextRenewal,
    bool? isTrial,
    DateTime? trialEnd,
    bool clearTrialEnd = false,
    bool? autoRenew,
    String? cancelUrl,
    bool clearCancelUrl = false,
    String? manageUrl,
    bool clearManageUrl = false,
    String? notes,
    List<int>? reminderDays,
    bool clearReminderDays = false,
  }) {
    return TrackedSub(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      provider: provider ?? this.provider,
      account: account ?? this.account,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      cycle: cycle ?? this.cycle,
      customDays: clearCustomDays ? null : (customDays ?? this.customDays),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      nextRenewal: nextRenewal ?? this.nextRenewal,
      isTrial: isTrial ?? this.isTrial,
      trialEnd: clearTrialEnd ? null : (trialEnd ?? this.trialEnd),
      autoRenew: autoRenew ?? this.autoRenew,
      cancelUrl: clearCancelUrl ? null : (cancelUrl ?? this.cancelUrl),
      manageUrl: clearManageUrl ? null : (manageUrl ?? this.manageUrl),
      notes: notes ?? this.notes,
      reminderDays: clearReminderDays
          ? null
          : (reminderDays ?? this.reminderDays),
      );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'category': category.name,
    'provider': provider,
    'account': account,
    'amount': amount,
    'currency': currency,
    'cycle': cycle.name,
    'customDays': customDays,
    'startDate': startDate == null ? null : dateOnlyString(startDate!),
    'nextRenewal': dateOnlyString(nextRenewal),
    'isTrial': isTrial,
    'trialEnd': trialEnd == null ? null : dateOnlyString(trialEnd!),
    'autoRenew': autoRenew,
    'cancelUrl': cancelUrl,
    'manageUrl': manageUrl,
    'notes': notes,
    'reminderDays': reminderDays,
  };

  factory TrackedSub.fromJson(Map<String, Object?> json) {
    return TrackedSub(
      id: json['id'] as String,
      name: json['name'] as String,
      category: _enumByName(SubCategory.values, json['category'], 'category'),
      provider: json['provider'] as String? ?? '',
      account: json['account'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?) ?? 'USD',
      cycle: _enumByName(BillingCycle.values, json['cycle'], 'billing cycle'),
      customDays: (json['customDays'] as num?)?.toInt(),
      startDate: _dateOnlyOrNull(json['startDate']),
      nextRenewal: parseDateOnly(json['nextRenewal'] as String),
      isTrial: json['isTrial'] as bool? ?? false,
      trialEnd: _dateOnlyOrNull(json['trialEnd']),
      autoRenew: json['autoRenew'] as bool? ?? true,
      cancelUrl: json['cancelUrl'] as String?,
      manageUrl: json['manageUrl'] as String?,
      notes: json['notes'] as String? ?? '',
      reminderDays: _intListOrNull(json['reminderDays']),
    );
  }
}


/// A saved provider: a place you pay, with the page where you manage or
/// cancel. Subscriptions refer to it by name, so deleting a provider never
/// breaks a subscription.
class ProviderRecord {
  const ProviderRecord({
    required this.id,
    required this.name,
    this.url = '',
    this.category,
  });

  final String id;
  final String name;
  final String url;
  final SubCategory? category;

  ProviderRecord copyWith({
    String? name,
    String? url,
    SubCategory? category,
    bool clearCategory = false,
  }) {
    return ProviderRecord(
      id: id,
      name: name ?? this.name,
      url: url ?? this.url,
      category: clearCategory ? null : (category ?? this.category),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'url': url,
    'category': category?.name,
  };

  factory ProviderRecord.fromJson(Map<String, Object?> json) {
    final rawCategory = json['category'];
    return ProviderRecord(
      id: json['id'] as String,
      name: json['name'] as String,
      url: json['url'] as String? ?? '',
      category: rawCategory == null
          ? null
          : _enumByName(SubCategory.values, rawCategory, 'category'),
    );
  }
}
