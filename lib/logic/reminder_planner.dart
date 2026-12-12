import 'format.dart';

enum ReminderEvent { renewal, trialEnd }

class PlannedReminder {
  const PlannedReminder({
    required this.notificationId,
    required this.entityId,
    required this.entityKind,
    required this.event,
    required this.offsetDays,
    required this.fireAt,
    required this.title,
    required this.body,
  });

  final int notificationId;
  final String entityId;
  final String entityKind;
  final ReminderEvent event;
  final int offsetDays;
  final DateTime fireAt;
  final String title;
  final String body;

  PlannedReminder copyWith({int? notificationId}) {
    return PlannedReminder(
      notificationId: notificationId ?? this.notificationId,
      entityId: entityId,
      entityKind: entityKind,
      event: event,
      offsetDays: offsetDays,
      fireAt: fireAt,
      title: title,
      body: body,
    );
  }
}

/// FNV-1a folded into a positive 31-bit id. Stable across process restarts,
/// unlike [String.hashCode], so a reboot can cancel the same notification.
int stableNotificationId(String input) {
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  if (hash == 0) return 1;
  return hash;
}

List<int> parseReminderDays(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const [];
  final days = <int>[];
  for (final part in trimmed.split(RegExp(r'[,\s]+'))) {
    final value = int.tryParse(part);
    if (value == null || value < 0 || value > 365) {
      throw const FormatException(
        'Use whole numbers from 0 to 365, separated by commas.',
      );
    }
    days.add(value);
  }
  return days;
}

/// [overrideDays] replaces [defaultDays]. An empty override means "use the
/// default". If that is also empty, the lead time is 3 days.
List<int> effectiveOffsets(List<int>? overrideDays, List<int> defaultDays) {
  final source = (overrideDays == null || overrideDays.isEmpty)
      ? defaultDays
      : overrideDays;
  final cleaned = source.where((day) => day >= 0 && day <= 365).toSet().toList();
  if (cleaned.isEmpty) return const [3];
  cleaned.sort((a, b) => b.compareTo(a));
  return cleaned;
}

DateTime reminderFireAt({
  required DateTime eventDate,
  required int offsetDays,
  required int hour,
  required int minute,
}) {
  final day = DateTime(eventDate.year, eventDate.month, eventDate.day - offsetDays);
  return DateTime(day.year, day.month, day.day, hour, minute);
}

String reminderTitle({
  required String name,
  required ReminderEvent event,
  required int offsetDays,
}) {
  final what = event == ReminderEvent.trialEnd ? 'trial ends' : 'renews';
  final when = switch (offsetDays) {
    0 => 'today',
    1 => 'tomorrow',
    _ => 'in $offsetDays days',
  };
  return '$name $what $when';
}

List<PlannedReminder> planReminders({
  required String entityId,
  required String entityKind,
  required String name,
  required String detail,
  required DateTime? renewalDate,
  required DateTime? trialEnd,
  required List<int>? reminderOverride,
  required List<int> defaultOffsets,
  required DateTime now,
  required int hour,
  required int minute,
}) {
  final offsets = effectiveOffsets(reminderOverride, defaultOffsets);
  final events = <(ReminderEvent, DateTime)>[
    if (renewalDate != null) (ReminderEvent.renewal, renewalDate),
    if (trialEnd != null) (ReminderEvent.trialEnd, trialEnd),
  ];
  final plans = <PlannedReminder>[];
  for (final (event, date) in events) {
    for (final offset in offsets) {
      final fireAt = reminderFireAt(
        eventDate: date,
        offsetDays: offset,
        hour: hour,
        minute: minute,
      );
      if (!fireAt.isAfter(now)) continue;
      final kind = event == ReminderEvent.trialEnd ? 'Trial ends' : 'Renews';
      plans.add(
        PlannedReminder(
          notificationId: stableNotificationId(
            '$entityKind|$entityId|${event.name}|$offset',
          ),
          entityId: entityId,
          entityKind: entityKind,
          event: event,
          offsetDays: offset,
          fireAt: fireAt,
          title: reminderTitle(name: name, event: event, offsetDays: offset),
          body: '$kind on ${shortDate(date)}. $detail'.trim(),
        ),
      );
    }
  }
  return plans;
}

List<PlannedReminder> assignUniqueIds(List<PlannedReminder> plans) {
  final used = <int>{};
  final unique = <PlannedReminder>[];
  for (final plan in plans) {
    var id = plan.notificationId;
    while (!used.add(id)) {
      id = (id + 1) & 0x7fffffff;
      if (id == 0) id = 1;
    }
    unique.add(plan.copyWith(notificationId: id));
  }
  return unique;
}
