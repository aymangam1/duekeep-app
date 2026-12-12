import 'package:material_ui/material_ui.dart';

import '../logic/date_math.dart';
import '../logic/format.dart';
import 'providers_page.dart';
import 'store_scope.dart';
import 'sub_editor.dart';
import 'sub_detail.dart';
import 'theme.dart';
import 'widgets.dart';

class SubsPage extends StatelessWidget {
  const SubsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = [...store.subscriptions]
          ..sort((a, b) => a.nextRenewal.compareTo(b.nextRenewal));
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Text('Subscriptions', style: displayStyle()),
            const SizedBox(height: 6),
            const Text(
              'AI tools, domains, hosting, and anything else with a renewal date.',
              style: TextStyle(color: Color(0xFF6E655C)),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProvidersPage()),
                  );
                },
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text('Manage providers'),
              ),
            ),
            const SizedBox(height: 8),
            if (items.isEmpty)
              EmptyState(
                icon: Icons.event_repeat_outlined,
                title: 'No subscriptions yet',
                message:
                    'Add an AI tool, a domain or a server to see how long is left and get a reminder before it renews.',
                actionLabel: 'Add a subscription',
                onAction: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SubEditorPage()),
                  );
                },
              )
            else
              for (final sub in items) ...[
                PaperCard(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SubDetailPage(subscriptionId: sub.id),
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sub.category.label, style: const TextStyle(fontSize: 12, color: Color(0xFF6E655C))),
                            Text(
                              sub.name,
                              style: const TextStyle(
                                fontFamily: 'Fraunces',
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${sub.provider.isEmpty ? sub.cycle.label : sub.provider} · ${priceLabel(sub.amount, sub.currency)} / ${perCycle(sub.cycle, sub.customDays)}',
                            ),
                            Text(
                              shortDate(sub.nextRenewal),
                              style: const TextStyle(color: Color(0xFF6E655C)),
                            ),
                          ],
                        ),
                      ),
                      DaysChip(days: daysRemaining(sub.nextRenewal, DateTime.now())),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
          ],
        );
      },
    );
  }
}
