import '../models/records.dart';
import 'reminder_planner.dart';

class Deadline {
  const Deadline({
    required this.entityId,
    required this.entityKind,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.event,
    required this.categoryKey,
    required this.searchText,
    required this.amount,
    required this.currency,
    required this.cycle,
    this.customDays,
    required this.autoRenew,
  });

  final String entityId;
  final String entityKind;
  final String title;
  final String subtitle;
  final DateTime date;
  final ReminderEvent event;
  final String categoryKey;
  final String searchText;
  final double amount;
  final String currency;
  final BillingCycle cycle;
  final int? customDays;
  final bool autoRenew;
}

List<Deadline> buildDeadlines({
  required List<MobileLine> lines,
  required List<TrackedSub> subscriptions,
}) {
  final items = <Deadline>[];
  for (final line in lines) {
    items.add(
      Deadline(
        entityId: line.id,
        entityKind: 'line',
        title: line.planName.isEmpty ? line.carrier.label : line.planName,
        subtitle: '${line.carrier.label} · ${line.phoneNumber}',
        date: line.renewalDate,
        event: ReminderEvent.renewal,
        categoryKey: 'mobile',
        searchText: [
          line.carrier.label,
          line.carrier.longLabel,
          line.phoneNumber,
          line.planName,
          line.notes,
        ].join(' ').toLowerCase(),
        amount: line.price,
        currency: line.currency,
        cycle: line.cycle,
        customDays: line.customDays,
        autoRenew: line.autoRenew,
      ),
    );
  }
  for (final sub in subscriptions) {
    items.add(
      Deadline(
        entityId: sub.id,
        entityKind: 'sub',
        title: sub.name,
        subtitle: _subSubtitle(sub, ReminderEvent.renewal),
        date: sub.nextRenewal,
        event: ReminderEvent.renewal,
        categoryKey: sub.category.name,
        searchText: _subSearch(sub),
        amount: sub.amount,
        currency: sub.currency,
        cycle: sub.cycle,
        customDays: sub.customDays,
        autoRenew: sub.autoRenew,
      ),
    );
    if (sub.isTrial && sub.trialEnd != null) {
      items.add(
        Deadline(
          entityId: sub.id,
          entityKind: 'sub',
          title: sub.name,
          subtitle: _subSubtitle(sub, ReminderEvent.trialEnd),
          date: sub.trialEnd!,
          event: ReminderEvent.trialEnd,
          categoryKey: sub.category.name,
          searchText: _subSearch(sub),
          amount: sub.amount,
          currency: sub.currency,
          cycle: sub.cycle,
          customDays: sub.customDays,
          autoRenew: sub.autoRenew,
        ),
      );
    }
  }
  items.sort((a, b) => a.date.compareTo(b.date));
  return items;
}

String _subSearch(TrackedSub sub) {
  return [
    sub.name,
    sub.provider,
    sub.account,
    sub.notes,
    sub.category.label,
  ].join(' ').toLowerCase();
}

String _subSubtitle(TrackedSub sub, ReminderEvent event) {
  final provider = sub.provider.isEmpty ? sub.category.label : sub.provider;
  final what = event == ReminderEvent.trialEnd ? 'Trial ends' : sub.cycle.label;
  final renew = sub.autoRenew ? 'Auto-renew on' : 'Auto-renew off';
  return '$provider · $what · $renew';
}

List<Deadline> filterDeadlines(
  List<Deadline> items, {
  required String query,
  required String categoryKey,
}) {
  final needle = query.trim().toLowerCase();
  return [
    for (final item in items)
      if (categoryKey == 'all' || item.categoryKey == categoryKey)
        if (needle.isEmpty || item.searchText.contains(needle)) item,
  ];
}
