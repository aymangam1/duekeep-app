import 'package:material_ui/material_ui.dart';

import '../logic/date_math.dart';
import '../logic/deadlines.dart';
import '../logic/format.dart';
import '../logic/reminder_planner.dart';
import '../logic/spend.dart';
import 'line_editor.dart';
import 'sub_editor.dart';
import 'store_scope.dart';
import 'sub_detail.dart';
import 'theme.dart';
import 'widgets.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _search = TextEditingController();
  String _category = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final all = buildDeadlines(
          lines: store.lines,
          subscriptions: store.subscriptions,
        );
        final visible = filterDeadlines(
          all,
          query: _search.text,
          categoryKey: _category,
        );
        final seen = <String>{};
        final totals = totalsByCurrency([
          for (final item in visible)
            if (seen.add('${item.entityKind}:${item.entityId}'))
              PricedItem(
                amount: item.amount,
                currency: item.currency,
                cycle: item.cycle,
                customDays: item.customDays,
              ),
        ]);
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Text('Duekeep', style: displayStyle()),
            const SizedBox(height: 6),
            const Text(
              'Subscriptions and mobile lines, kept on this phone.',
              style: TextStyle(color: Color(0xFF6E655C)),
            ),
            if (!store.permissions.notifications) ...[
              const SizedBox(height: 16),
              const PaperCard(
                child: Text(
                  'Reminders stay quiet until you allow notifications in Settings.',
                ),
              ),
            ],
            const SizedBox(height: 18),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search name, provider, number, notes',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final choice in _filters)
                  FilterChip(
                    label: Text(choice.$2),
                    selected: _category == choice.$1,
                    onSelected: (_) => setState(() => _category = choice.$1),
                    showCheckmark: false,
                    selectedColor: greenSoft,
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const SectionLabel('ENDING SOON'),
            if (all.isEmpty)
              EmptyState(
                icon: Icons.event_available_outlined,
                title: 'Nothing to track yet',
                message:
                    'Add a subscription or a mobile line. The ones ending soonest will show up here.',
                actionLabel: 'Add a subscription',
                onAction: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SubEditorPage()),
                  );
                },
              )
            else if (visible.isEmpty)
              const PaperCard(
                child: Text('Nothing matches. Clear the search or the filter.'),
              )
            else
              for (final item in visible) ...[
                PaperCard(
                  onTap: () => _open(context, item),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.event == ReminderEvent.trialEnd
                                  ? '${item.title} trial'
                                  : item.title,
                              style: const TextStyle(
                                fontFamily: 'Fraunces',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(item.subtitle),
                            const SizedBox(height: 4),
                            Text(
                              '${shortDate(item.date)} · ${priceLabel(item.amount, item.currency)} / ${perCycle(item.cycle, item.customDays)}',
                              style: const TextStyle(color: Color(0xFF6E655C)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      DaysChip(days: daysRemaining(item.date, DateTime.now())),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 12),
            const SectionLabel('SPENDING'),
            if (totals.isEmpty)
              const PaperCard(
                child: Text(
                  'No recurring prices in this view. One-time charges are left out. Edit an item and set what you pay.',
                ),
              )
            else
              for (final total in totals) ...[
                PaperCard(
                  child: Row(
                    children: [
                      Text(
                        total.currency,
                        style: const TextStyle(
                          fontFamily: 'Fraunces',
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${money(total.monthly, total.currency)} / month'),
                          Text('${money(total.yearly, total.currency)} / year'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 8),
            const Text(
              'Monthly and yearly figures are the recurring cost of what you are looking at. Weekly plans use 52 weeks. Custom plans use a 30-day month. Currencies are not converted.',
              style: TextStyle(color: Color(0xFF6E655C), fontSize: 13),
            ),
          ],
        );
      },
    );
  }

  void _open(BuildContext context, Deadline item) {
    final page = item.entityKind == 'line'
        ? LineEditorPage(lineId: item.entityId)
        : SubDetailPage(subscriptionId: item.entityId);
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

const _filters = <(String, String)>[
  ('all', 'All'),
  ('ai', 'AI tools'),
  ('domain', 'Domains'),
  ('hosting', 'Hosting'),
  ('mobile', 'Mobile'),
  ('other', 'Other'),
];
