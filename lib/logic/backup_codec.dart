import 'dart:convert';

import '../models/records.dart';
import 'ussd_codes.dart';

class AppSettings {
  const AppSettings({
    required this.defaultReminderDays,
    required this.reminderHour,
    required this.reminderMinute,
    required this.periodicRefresh,
    required this.periodicHours,
    required this.skipUssdWarning,
    required this.ussd,
  });

  final List<int> defaultReminderDays;
  final int reminderHour;
  final int reminderMinute;
  final bool periodicRefresh;
  final int periodicHours;
  final bool skipUssdWarning;
  final Map<Carrier, UssdCodeSet> ussd;

  static AppSettings initial() {
    return AppSettings(
      defaultReminderDays: const [3],
      reminderHour: 9,
      reminderMinute: 0,
      periodicRefresh: false,
      periodicHours: 24,
      skipUssdWarning: false,
      ussd: defaultUssdCodes(),
    );
  }

  AppSettings copyWith({
    List<int>? defaultReminderDays,
    int? reminderHour,
    int? reminderMinute,
    bool? periodicRefresh,
    int? periodicHours,
    bool? skipUssdWarning,
    Map<Carrier, UssdCodeSet>? ussd,
  }) {
    return AppSettings(
      defaultReminderDays: defaultReminderDays ?? this.defaultReminderDays,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      periodicRefresh: periodicRefresh ?? this.periodicRefresh,
      periodicHours: periodicHours ?? this.periodicHours,
      skipUssdWarning: skipUssdWarning ?? this.skipUssdWarning,
      ussd: ussd ?? this.ussd,
    );
  }

  Map<String, Object?> toJson() => {
    'defaultReminderDays': defaultReminderDays,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'periodicRefresh': periodicRefresh,
    'periodicHours': periodicHours,
    'skipUssdWarning': skipUssdWarning,
    'ussd': {
      for (final entry in ussd.entries) entry.key.name: entry.value.toJson(),
    },
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final defaults = (json['defaultReminderDays'] as List?)
            ?.map((item) => (item as num).toInt())
            .where((day) => day >= 0 && day <= 365)
            .toList() ??
        const [3];
    final hour = (json['reminderHour'] as num?)?.toInt() ?? 9;
    final minute = (json['reminderMinute'] as num?)?.toInt() ?? 0;
    final hours = (json['periodicHours'] as num?)?.toInt() ?? 24;
    return AppSettings(
      defaultReminderDays: defaults.isEmpty ? const [3] : defaults,
      reminderHour: hour.clamp(0, 23),
      reminderMinute: minute.clamp(0, 59),
      periodicRefresh: json['periodicRefresh'] as bool? ?? false,
      periodicHours: hours < 12 ? 24 : hours,
      skipUssdWarning: json['skipUssdWarning'] as bool? ?? false,
      ussd: _ussdFromJson(json['ussd']),
    );
  }
}

Map<Carrier, UssdCodeSet> _ussdFromJson(Object? raw) {
  final codes = defaultUssdCodes();
  if (raw is! Map) return codes;
  for (final carrier in Carrier.values) {
    final value = raw[carrier.name];
    if (value is Map) codes[carrier] = UssdCodeSet.fromJson(value);
  }
  return codes;
}

class BackupBundle {
  const BackupBundle({
    required this.exportedAt,
    required this.settings,
    required this.lines,
    required this.subscriptions,
    this.providers,
  });

  static const version = 1;

  final DateTime exportedAt;
  final AppSettings settings;
  final List<MobileLine> lines;
  final List<TrackedSub> subscriptions;

  /// Null for backups made before providers existed. Importing such a backup
  /// leaves the saved providers alone.
  final List<ProviderRecord>? providers;

  Map<String, Object?> toJson() => {
    'version': version,
    'exportedAt': exportedAt.toIso8601String(),
    'settings': settings.toJson(),
    'lines': [for (final line in lines) line.toJson()],
    'subscriptions': [for (final sub in subscriptions) sub.toJson()],
    if (providers != null)
      'providers': [for (final item in providers!) item.toJson()],
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory BackupBundle.decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map) {
      throw const FormatException('Backup must be a JSON object.');
    }
    return BackupBundle.fromJson(Map<String, Object?>.from(decoded));
  }

  factory BackupBundle.fromJson(Map<String, Object?> json) {
    final version = json['version'];
    if (version != BackupBundle.version) {
      throw FormatException('This backup is version $version. Duekeep reads version ${BackupBundle.version}.');
    }
    final settingsRaw = json['settings'];
    if (settingsRaw is! Map) {
      throw const FormatException('Backup is missing settings.');
    }
    final linesRaw = json['lines'];
    final subsRaw = json['subscriptions'];
    if (linesRaw is! List || subsRaw is! List) {
      throw const FormatException('Backup is missing lines or subscriptions.');
    }
    final providersRaw = json['providers'];
    return BackupBundle(
      providers: providersRaw is List
          ? [
              for (final item in providersRaw)
                ProviderRecord.fromJson(Map<String, Object?>.from(item as Map)),
            ]
          : null,
      exportedAt: DateTime.parse(json['exportedAt'] as String),
      settings: AppSettings.fromJson(Map<String, Object?>.from(settingsRaw)),
      lines: [
        for (final item in linesRaw)
          MobileLine.fromJson(Map<String, Object?>.from(item as Map)),
      ],
      subscriptions: [
        for (final item in subsRaw)
          TrackedSub.fromJson(Map<String, Object?>.from(item as Map)),
      ],
    );
  }
}
