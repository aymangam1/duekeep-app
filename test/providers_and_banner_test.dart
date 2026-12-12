import 'package:duekeep/data/app_store.dart';
import 'package:duekeep/data/seed.dart';
import 'package:duekeep/logic/backup_codec.dart';
import 'package:duekeep/models/records.dart';
import 'package:duekeep/ui/theme.dart';
import 'package:duekeep/ui/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('providers', () {
    test('default providers carry no personal data', () {
      final providers = defaultProviders();
      expect(providers, isNotEmpty);
      for (final item in providers) {
        expect(item.name, isNotEmpty);
        expect(Uri.parse(item.url).scheme, 'https');
      }
      expect(providers.map((item) => item.id).toSet().length, providers.length);
    });

    test('a provider survives a JSON round trip', () {
      const provider = ProviderRecord(
        id: 'p1',
        name: 'Example Host',
        url: 'https://example.com/billing',
        category: SubCategory.hosting,
      );
      final copy = ProviderRecord.fromJson(provider.toJson());
      expect(copy.name, 'Example Host');
      expect(copy.url, 'https://example.com/billing');
      expect(copy.category, SubCategory.hosting);
      final none = ProviderRecord.fromJson(
        const ProviderRecord(id: 'p2', name: 'Plain').toJson(),
      );
      expect(none.category, isNull);
      expect(none.url, '');
    });

    test('a backup carries providers, and an old backup still reads', () {
      final bundle = BackupBundle(
        exportedAt: DateTime.utc(2026, 12, 12),
        settings: AppSettings.initial(),
        lines: const [],
        subscriptions: const [],
        providers: const [ProviderRecord(id: 'p1', name: 'Example Host')],
      );
      final again = BackupBundle.decode(bundle.encode());
      expect(again.providers!.single.name, 'Example Host');
      final old = BackupBundle(
        exportedAt: DateTime.utc(2026, 12, 12),
        settings: AppSettings.initial(),
        lines: const [],
        subscriptions: const [],
      );
      expect(BackupBundle.decode(old.encode()).providers, isNull);
    });

    test('legacy example ids are the two 1.0.1 seeds', () {
      expect(legacySeedIds, ['seed-nezam-co', 'seed-meta-verified']);
    });
  });

  group('refresh errors', () {
    test('permission messages are left to their own cards', () {
      expect(displayableError(null), isNull);
      expect(displayableError(''), isNull);
      expect(displayableError(phonePermissionMessage), isNull);
      expect(
        displayableError('$phonePermissionMessage\n$usageAccessMessage'),
        isNull,
      );
      expect(
        displayableError('$usageAccessMessage\nThe carrier did not answer.'),
        'The carrier did not answer.',
      );
    });
  });

  group('DismissibleBanner', () {
    Widget host(Widget child) =>
        MaterialApp(theme: duekeepTheme(), home: Scaffold(body: child));

    testWidgets('the X button hides it and reports the dismissal', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        host(DismissibleBanner(message: 'Something failed', onDismiss: () => dismissed++)),
      );
      expect(find.text('Something failed'), findsOneWidget);
      await tester.tap(find.byTooltip('Dismiss'));
      await tester.pump();
      expect(find.text('Something failed'), findsNothing);
      expect(dismissed, 1);
      await tester.pump(const Duration(seconds: 10));
      expect(dismissed, 1);
    });

    testWidgets('it hides itself after about 8 seconds', (tester) async {
      var dismissed = 0;
      await tester.pumpWidget(
        host(DismissibleBanner(message: 'Slow down', onDismiss: () => dismissed++)),
      );
      await tester.pump(const Duration(seconds: 7));
      expect(find.text('Slow down'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Slow down'), findsNothing);
      expect(dismissed, 1);
    });
  });
}
