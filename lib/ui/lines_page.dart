import 'package:material_ui/material_ui.dart';

import '../logic/date_math.dart';
import '../data/app_store.dart';
import '../logic/format.dart';
import '../models/records.dart';
import 'line_editor.dart';
import 'links.dart';
import 'permission_cards.dart';
import 'store_scope.dart';
import 'theme.dart';
import 'widgets.dart';

class LinesPage extends StatelessWidget {
  const LinesPage({super.key, this.visit = 0});

  final int visit;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Text('Lines', style: displayStyle()),
            const SizedBox(height: 6),
            const Text(
              'Vodafone, e&, WE, and Orange. Refresh reads USSD and the phone\'s mobile-data counter. You can always type the numbers yourself.',
              style: TextStyle(color: Color(0xFF6E655C)),
            ),
            const SizedBox(height: 16),
            if (store.lines.isNotEmpty) PermissionCards(visit: visit),
            if (store.lines.isEmpty)
              EmptyState(
                icon: Icons.sim_card_outlined,
                title: 'No lines yet',
                message:
                    'Add the SIMs you want to watch. Duekeep keeps balance, minutes, data and the renewal date for each one.',
                actionLabel: 'Add a line',
                onAction: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LineEditorPage()),
                  );
                },
              )
            else
              for (final line in store.lines) ...[
                _LineCard(line: line),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({required this.line});

  final MobileLine line;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final days = daysRemaining(line.renewalDate, DateTime.now());
    return PaperCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LineEditorPage(lineId: line.id)),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: carrierColor(line.carrier),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                line.carrier.label.toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh from the carrier',
                onPressed: store.refreshing
                    ? null
                    : () => refreshLines(context, line.id),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Text(
            line.phoneNumber,
            style: const TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${line.planName.isEmpty ? 'No plan name' : line.planName} · renews ${shortDate(line.renewalDate)}',
          ),
          const SizedBox(height: 8),
          DaysChip(days: days),
          const SizedBox(height: 14),
          Row(
            children: [
              StatTile(label: 'Balance', value: _num(line.balance, line.currency)),
              StatTile(label: 'Minutes', value: _plain(line.remainingMinutes)),
              StatTile(
                label: 'Data left',
                value: line.remainingDataMb == null
                    ? '—'
                    : dataSize(line.remainingDataMb!),
              ),
              StatTile(label: 'Mixes', value: _plain(line.remainingMixes)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            line.dataUsedMb == null
                ? 'Data used this cycle: not read'
                : 'Data used this cycle: ${dataSize(line.dataUsedMb!)} (this phone, not the carrier)',
            style: const TextStyle(color: Color(0xFF6E655C), fontSize: 13),
          ),
          if (displayableError(line.lastRefreshError) != null) ...[
            const SizedBox(height: 10),
            DismissibleBanner(
              key: ValueKey('err-${line.id}-${line.lastRefreshedAt}'),
              message: displayableError(line.lastRefreshError)!,
              onDismiss: () => store.clearLineError(line.id),
            ),
          ],
        ],
      ),
    );
  }

  String _plain(double? value) => value == null ? '—' : trimNumber(value);

  String _num(double? value, String currency) =>
      value == null ? '—' : money(value, currency);
}

Future<void> refreshLines(BuildContext context, String? onlyId) async {
  final store = StoreScope.of(context);
  if (!store.settings.skipUssdWarning) {
    final choice = await confirmUssdChoice(context);
    if (!choice.go || !context.mounted) return;
    if (choice.skipNext) {
      await store.saveSettings(store.settings.copyWith(skipUssdWarning: true));
    }
  }
  if (!context.mounted) return;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const AlertDialog(
      content: Row(
        children: [
          CircularProgressIndicator(),
          SizedBox(width: 16),
          Expanded(child: Text('Asking the carrier. This can take a minute.')),
        ],
      ),
    ),
  );
  var summary = 'Refresh finished.';
  try {
    summary = onlyId == null
        ? await store.refreshAllLines()
        : await store.refreshLine(onlyId);
  } catch (error) {
    summary = error.toString();
  }
  if (context.mounted) {
    Navigator.of(context).pop();
    toastFrom(context, summary);
  }
}

void toastFrom(BuildContext context, String message) => toast(context, message);
