import 'package:duekeep/logic/backup_codec.dart';
import 'package:duekeep/logic/deadlines.dart';
import 'package:duekeep/logic/spend.dart';
import 'package:duekeep/logic/ussd_codes.dart';
import 'package:duekeep/models/records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('backup round trip keeps lines, subscriptions, and ussd edits', () {
    final settings = AppSettings.initial().copyWith(
      defaultReminderDays: const [7, 3, 1],
      periodicRefresh: true,
      ussd: {
        ...AppSettings.initial().ussd,
        Carrier.vodafone: const UssdCodeSet(
          balance: '*868#',
          minutes: '*555#',
          data: '*555#',
          mixes: '',
        ),
      },
    );
    final bundle = BackupBundle(
      exportedAt: DateTime.utc(2026, 12, 11, 12),
      settings: settings,
      lines: [
        MobileLine(
          id: 'line-1',
          carrier: Carrier.we,
          phoneNumber: '01000000001',
          planName: 'WE Air',
          renewalDate: DateTime(2027, 1, 5),
          price: 150,
          currency: 'EGP',
          cycle: BillingCycle.monthly,
          balance: 20,
          remainingMinutes: 40,
          remainingDataMb: 2048,
          remainingMixes: 3,
          notes: 'home',
          reminderDays: const [2],
        ),
      ],
      subscriptions: [
        TrackedSub(
          id: 'sub-1',
          name: 'example.org',
          category: SubCategory.domain,
          provider: 'GoDaddy',
          account: 'user@example.com',
          amount: 20,
          currency: 'USD',
          cycle: BillingCycle.yearly,
          nextRenewal: DateTime(2027, 1, 22),
          autoRenew: true,
          manageUrl: 'https://dcc.godaddy.com/control/portfolio',
          cancelUrl: 'https://account.godaddy.com/subscriptions',
          notes: 'Example',
        ),
      ],
    );

    final restored = BackupBundle.decode(bundle.encode());
    expect(restored.lines.single.carrier, Carrier.we);
    expect(restored.lines.single.remainingDataMb, 2048);
    expect(restored.lines.single.reminderDays, [2]);
    expect(restored.subscriptions.single.nextRenewal, DateTime(2027, 1, 22));
    expect(restored.subscriptions.single.autoRenew, isTrue);
    expect(restored.settings.defaultReminderDays, [7, 3, 1]);
    expect(restored.settings.ussd[Carrier.vodafone]!.balance, '*868#');
    expect(restored.settings.ussd[Carrier.orange]!.balance, '*100#');
    expect(restored.exportedAt, DateTime.utc(2026, 12, 11, 12));
  });

  test('a future backup version is rejected', () {
    expect(
      () => BackupBundle.decode('{"version": 2}'),
      throwsFormatException,
    );
  });

  test('dashboard filters sort by date and do not double count spend', () {
    final items = buildDeadlines(
      lines: [
        MobileLine(
          id: 'l',
          carrier: Carrier.orange,
          phoneNumber: '01000000002',
          planName: 'Orange 100',
          renewalDate: DateTime(2026, 12, 20),
          price: 100,
          currency: 'EGP',
          cycle: BillingCycle.monthly,
        ),
      ],
      subscriptions: [
        TrackedSub(
          id: 'domain',
          name: 'example.org',
          category: SubCategory.domain,
          provider: 'GoDaddy',
          account: '',
          amount: 120,
          currency: 'USD',
          cycle: BillingCycle.yearly,
          nextRenewal: DateTime(2027, 1, 22),
        ),
        TrackedSub(
          id: 'trial',
          name: 'Cursor',
          category: SubCategory.ai,
          provider: 'Cursor',
          account: 'user',
          amount: 20,
          currency: 'USD',
          cycle: BillingCycle.monthly,
          nextRenewal: DateTime(2027, 1, 1),
          isTrial: true,
          trialEnd: DateTime(2026, 12, 18),
        ),
      ],
    );
    expect(items.map((item) => item.title).toList(), [
      'Cursor',
      'Orange 100',
      'Cursor',
      'example.org',
    ]);
    expect(items.first.event.name, 'trialEnd');

    final ai = filterDeadlines(items, query: 'user', categoryKey: 'ai');
    expect(ai, hasLength(2));
    final priced = <String>{};
    final spend = totalsByCurrency([
      for (final item in ai)
        if (priced.add('${item.entityKind}:${item.entityId}'))
          PricedItem(
            amount: item.amount,
            currency: item.currency,
            cycle: item.cycle,
            customDays: item.customDays,
          ),
    ]);
    expect(spend.single.currency, 'USD');
    expect(spend.single.monthly, 20);

    final domains = filterDeadlines(items, query: '', categoryKey: 'domain');
    expect(domains.single.title, 'example.org');
  });
}
