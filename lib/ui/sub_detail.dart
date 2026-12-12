import 'package:material_ui/material_ui.dart';

import '../logic/date_math.dart';
import '../logic/format.dart';
import '../models/records.dart';
import 'links.dart';
import 'store_scope.dart';
import 'sub_editor.dart';
import 'theme.dart';
import 'widgets.dart';

class SubDetailPage extends StatelessWidget {
  const SubDetailPage({super.key, required this.subscriptionId});

  final String subscriptionId;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        TrackedSub? sub;
        for (final item in store.subscriptions) {
          if (item.id == subscriptionId) sub = item;
        }
        if (sub == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('This subscription was deleted.')),
          );
        }
        final current = sub;
        final days = daysRemaining(current.nextRenewal, DateTime.now());
        return Scaffold(
          appBar: AppBar(
            title: const Text('Subscription'),
            actions: [
              IconButton(
                tooltip: 'Edit',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SubEditorPage(subscriptionId: current.id),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(current.category.label, style: const TextStyle(color: Color(0xFF6E655C))),
              const SizedBox(height: 4),
              Text(current.name, style: displayStyle()),
              const SizedBox(height: 12),
              DaysChip(days: days),
              const SizedBox(height: 16),
              PaperCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${shortDate(current.nextRenewal)} · ${current.cycle.label}'),
                    const SizedBox(height: 6),
                    Text(
                      '${priceLabel(current.amount, current.currency)} / ${perCycle(current.cycle, current.customDays)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    if (current.provider.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(current.provider),
                    ],
                    if (current.account.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(current.account),
                    ],
                    const SizedBox(height: 8),
                    Text(current.autoRenew ? 'Auto-renew is on' : 'Auto-renew is off'),
                    if (current.isTrial && current.trialEnd != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Trial ends ${shortDate(current.trialEnd!)} · ${daysLabel(daysRemaining(current.trialEnd!, DateTime.now()))}',
                      ),
                    ],
                    if (current.notes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(current.notes),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: (current.cancelUrl ?? '').isEmpty
                          ? null
                          : () => openExternal(context, current.cancelUrl),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: (current.manageUrl ?? '').isEmpty
                          ? null
                          : () => openExternal(context, current.manageUrl),
                      child: const Text('Renew'),
                    ),
                  ),
                ],
              ),
              if ((current.cancelUrl ?? '').isEmpty && (current.manageUrl ?? '').isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Add a cancel or manage link to open it in the browser.',
                    style: TextStyle(color: Color(0xFF6E655C)),
                  ),
                ),
              if (current.cycle != BillingCycle.oneTime) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => store.markSubscriptionRenewed(current.id),
                  child: const Text('Mark renewed'),
                ),
                const Text(
                  'Moves the renewal date forward by one cycle.',
                  style: TextStyle(color: Color(0xFF6E655C), fontSize: 13),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
