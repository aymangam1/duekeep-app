import 'package:duekeep/logic/reminder_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 11, 8);
  final renewal = DateTime(2026, 12, 21);

  List<PlannedReminder> plan({
    List<int>? override,
    List<int> defaults = const [3],
    DateTime? trialEnd,
    DateTime? at,
    DateTime? event,
  }) {
    return planReminders(
      entityId: 'plan',
      entityKind: 'sub',
      name: 'Example Plus',
      detail: 'Example Plus. Price not set / month.',
      renewalDate: event ?? renewal,
      trialEnd: trialEnd,
      reminderOverride: override,
      defaultOffsets: defaults,
      now: at ?? now,
      hour: 9,
      minute: 0,
    );
  }

  test('default lead time is three days at the chosen hour', () {
    final plans = plan();
    expect(plans, hasLength(1));
    expect(plans.single.title, 'Example Plus renews in 3 days');
    expect(plans.single.fireAt, DateTime(2026, 12, 18, 9));
    expect(plans.single.body, contains('21 Dec 2026'));
  });

  test('a reminder whose time has passed is skipped', () {
    final plans = plan(at: DateTime(2026, 12, 18, 10), override: const [3, 1]);
    expect(plans.map((item) => item.offsetDays).toList(), [1]);
    expect(plans.single.fireAt, DateTime(2026, 12, 20, 9));
    expect(plans.single.title, 'Example Plus renews tomorrow');
  });

  test('several offsets and a trial are both scheduled', () {
    final plans = plan(
      override: const [7, 3, 1],
      trialEnd: DateTime(2026, 12, 15),
    );
    // 7 days before 15 Dec is 8 Dec, which is already past 11 Dec.
    expect(
      plans.map((item) => '${item.event.name}:${item.offsetDays}').toList(),
      ['renewal:7', 'renewal:3', 'renewal:1', 'trialEnd:3', 'trialEnd:1'],
    );
    expect(
      plans.firstWhere((item) => item.event == ReminderEvent.trialEnd && item.offsetDays == 1).title,
      'Example Plus trial ends tomorrow',
    );
  });

  test('override replaces the default, and an empty one does not', () {
    expect(plan(override: const [7]).single.offsetDays, 7);
    expect(plan(override: const [], defaults: const [7, 1]).map((item) => item.offsetDays), [7, 1]);
    expect(plan(defaults: const []).single.offsetDays, 3);
    expect(effectiveOffsets(const [1, 7, 7, -1], const [3]), [7, 1]);
  });

  test('nothing is scheduled after the date has passed', () {
    expect(plan(event: DateTime(2026, 12, 1)), isEmpty);
  });

  test('ids are stable and collisions are moved aside', () {
    final first = plan().single.notificationId;
    final second = plan().single.notificationId;
    expect(first, second);
    expect(first, greaterThan(0));

    final plans = plan();
    final collided = assignUniqueIds([
      plans.single,
      plans.single.copyWith(notificationId: plans.single.notificationId),
    ]);
    expect(collided[0].notificationId, isNot(collided[1].notificationId));
  });

  test('calendar subtraction crosses a month boundary', () {
    expect(
      reminderFireAt(
        eventDate: DateTime(2026, 3, 1),
        offsetDays: 3,
        hour: 9,
        minute: 15,
      ),
      DateTime(2026, 2, 26, 9, 15),
    );
  });

  test('reminder day text rejects junk', () {
    expect(parseReminderDays('7, 3, 1'), [7, 3, 1]);
    expect(parseReminderDays(''), isEmpty);
    expect(() => parseReminderDays('soon'), throwsFormatException);
    expect(() => parseReminderDays('400'), throwsFormatException);
  });
}
