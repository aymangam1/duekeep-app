import 'package:material_ui/material_ui.dart';

import '../data/ids.dart';
import '../logic/format.dart';
import '../logic/reminder_planner.dart';
import '../models/records.dart';
import 'links.dart';
import 'providers_page.dart';
import 'store_scope.dart';
import 'widgets.dart';

class SubEditorPage extends StatefulWidget {
  const SubEditorPage({super.key, this.subscriptionId});

  final String? subscriptionId;

  @override
  State<SubEditorPage> createState() => _SubEditorPageState();
}

class _SubEditorPageState extends State<SubEditorPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _provider;
  late final TextEditingController _account;
  late final TextEditingController _amount;
  late final TextEditingController _currency;
  late final TextEditingController _customDays;
  late final TextEditingController _cancel;
  late final TextEditingController _manage;
  late final TextEditingController _notes;
  late final TextEditingController _reminders;
  late SubCategory _category;
  late BillingCycle _cycle;
  DateTime? _start;
  late DateTime _renewal;
  late bool _trial;
  DateTime? _trialEnd;
  late bool _autoRenew;
  late bool _defaultReminders;
  String? _id;
  String? _appliedUrl;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _provider = TextEditingController();
    _account = TextEditingController();
    _amount = TextEditingController(text: '0');
    _currency = TextEditingController(text: 'USD');
    _customDays = TextEditingController(text: '30');
    _cancel = TextEditingController();
    _manage = TextEditingController();
    _notes = TextEditingController();
    _reminders = TextEditingController();
    _category = SubCategory.other;
    _cycle = BillingCycle.monthly;
    _renewal = DateTime.now();
    _trial = false;
    _autoRenew = true;
    _defaultReminders = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final existing = _find();
    if (existing != null) {
      _id = existing.id;
      _name.text = existing.name;
      _category = existing.category;
      _provider.text = existing.provider;
      _account.text = existing.account;
      _amount.text = trimNumber(existing.amount);
      _currency.text = existing.currency;
      _cycle = existing.cycle;
      _customDays.text = '${existing.customDays ?? 30}';
      _start = existing.startDate;
      _renewal = existing.nextRenewal;
      _trial = existing.isTrial;
      _trialEnd = existing.trialEnd;
      _autoRenew = existing.autoRenew;
      _cancel.text = existing.cancelUrl ?? '';
      _manage.text = existing.manageUrl ?? '';
      _notes.text = existing.notes;
      _defaultReminders = existing.reminderDays == null;
      _reminders.text = (existing.reminderDays ?? const <int>[]).join(', ');
      _appliedUrl = StoreScope.of(context).providerNamed(existing.provider)?.url;
    }
    _ready = true;
  }

  TrackedSub? _find() {
    final id = widget.subscriptionId;
    if (id == null) return null;
    for (final sub in StoreScope.of(context).subscriptions) {
      if (sub.id == id) return sub;
    }
    return null;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _provider,
      _account,
      _amount,
      _currency,
      _customDays,
      _cancel,
      _manage,
      _notes,
      _reminders,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Picks a saved provider. Its link fills the cancel and manage fields while
  /// they are empty or still hold the previous provider's link.
  void _pickProvider(String name) {
    final store = StoreScope.of(context);
    final provider = name.isEmpty ? null : store.providerNamed(name);
    setState(() {
      _provider.text = name;
      if (provider == null) return;
      final cancelUntouched =
          _cancel.text.trim().isEmpty || _cancel.text.trim() == _appliedUrl;
      final manageUntouched =
          _manage.text.trim().isEmpty || _manage.text.trim() == _appliedUrl;
      if (_name.text.trim().isEmpty) _name.text = provider.name;
      if (provider.category != null) _category = provider.category!;
      if (provider.url.isNotEmpty) {
        if (cancelUntouched) _cancel.text = provider.url;
        if (manageUntouched) _manage.text = provider.url;
      }
      _appliedUrl = provider.url;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subscriptionId == null ? 'Add subscription' : 'Edit subscription'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SubCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final category in SubCategory.values)
                  DropdownMenuItem(value: category, child: Text(category.label)),
              ],
              onChanged: (value) => setState(() => _category = value ?? _category),
            ),
            const SizedBox(height: 12),
            _providerPicker(),
            const SizedBox(height: 12),
            TextFormField(
              controller: _account,
              decoration: const InputDecoration(
                labelText: 'Account',
                hintText: 'Username or email it is registered under',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Amount'),
                    validator: (value) {
                      final amount = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
                      if ((value ?? '').trim().isEmpty) return null;
                      if (amount == null || amount < 0) return 'Enter an amount';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _currency,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(labelText: 'Currency'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<BillingCycle>(
              initialValue: _cycle,
              decoration: const InputDecoration(labelText: 'Billing cycle'),
              items: [
                for (final cycle in BillingCycle.values)
                  DropdownMenuItem(value: cycle, child: Text(cycle.label)),
              ],
              onChanged: (value) => setState(() => _cycle = value ?? _cycle),
            ),
            if (_cycle == BillingCycle.custom) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _customDays,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Every N days'),
                validator: (value) {
                  final days = int.tryParse(value?.trim() ?? '');
                  if (days == null || days < 1) return 'Enter a number of days';
                  return null;
                },
              ),
            ],
            _dateTile('Start date', _start, (value) => setState(() => _start = value), allowClear: true),
            _dateTile('Next renewal or expiry', _renewal, (value) {
              if (value != null) setState(() => _renewal = value);
            }),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-renew'),
              value: _autoRenew,
              onChanged: (value) => setState(() => _autoRenew = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Free trial'),
              value: _trial,
              onChanged: (value) => setState(() => _trial = value),
            ),
            if (_trial)
              _dateTile('Trial end', _trialEnd, (value) => setState(() => _trialEnd = value)),
            const SectionLabel('LINKS'),
            TextFormField(
              controller: _cancel,
              decoration: const InputDecoration(labelText: 'Cancel page URL'),
              validator: _url,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _manage,
              decoration: const InputDecoration(labelText: 'Renew or manage page URL'),
              validator: _url,
            ),
            const SectionLabel('REMINDERS'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Use the default from Settings'),
              value: _defaultReminders,
              onChanged: (value) => setState(() => _defaultReminders = value),
            ),
            if (!_defaultReminders)
              TextFormField(
                controller: _reminders,
                decoration: const InputDecoration(
                  labelText: 'Days before',
                  hintText: '7, 3, 1',
                ),
                validator: (value) {
                  try {
                    parseReminderDays(value ?? '');
                    return null;
                  } on FormatException catch (error) {
                    return error.message;
                  }
                },
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Notes'),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _save, child: const Text('Save')),
            if (widget.subscriptionId != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: _delete, child: const Text('Delete subscription')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _providerPicker() {
    final store = StoreScope.of(context);
    final saved = [for (final item in store.providers) item.name];
    final current = _provider.text.trim();
    final isSaved = saved.any((name) => name.toLowerCase() == current.toLowerCase());
    final value = current.isEmpty
        ? ''
        : (isSaved
              ? saved.firstWhere(
                  (name) => name.toLowerCase() == current.toLowerCase(),
                )
              : current);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('provider-${saved.join('|')}-$value'),
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Provider'),
          items: [
            const DropdownMenuItem(value: '', child: Text('No provider')),
            for (final name in saved)
              DropdownMenuItem(value: name, child: Text(name)),
            if (current.isNotEmpty && !isSaved)
              DropdownMenuItem(
                value: current,
                child: Text('$current (not saved)'),
              ),
          ],
          onChanged: (picked) => _pickProvider(picked ?? ''),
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
      ],
    );
  }

  Widget _dateTile(
    String label,
    DateTime? date,
    ValueChanged<DateTime?> onChanged, {
    bool allowClear = false,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(date == null ? 'Not set' : shortDate(date)),
      trailing: allowClear && date != null
          ? IconButton(
              tooltip: 'Clear',
              onPressed: () => onChanged(null),
              icon: const Icon(Icons.close),
            )
          : const Icon(Icons.calendar_today_outlined),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date ?? DateTime.now(),
          firstDate: DateTime(DateTime.now().year - 5),
          lastDate: DateTime(DateTime.now().year + 15),
        );
        if (picked != null) onChanged(picked);
      },
    );
  }

  String? _url(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'Use an http or https link';
    }
    return null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_trial && _trialEnd == null) {
      toast(context, 'Set the trial end date, or turn the trial off.');
      return;
    }
    final amountText = _amount.text.trim();
    final amount = amountText.isEmpty
        ? 0.0
        : double.parse(amountText.replaceAll(',', '.'));
    List<int>? reminders;
    if (!_defaultReminders) {
      reminders = parseReminderDays(_reminders.text);
      if (reminders.isEmpty) reminders = const [3];
    }
    final currency = _currency.text.trim().toUpperCase();
    final sub = TrackedSub(
      id: _id ?? newId(),
      name: _name.text.trim(),
      category: _category,
      provider: _provider.text.trim(),
      account: _account.text.trim(),
      amount: amount,
      currency: currency.isEmpty ? 'USD' : currency,
      cycle: _cycle,
      customDays: _cycle == BillingCycle.custom ? int.parse(_customDays.text.trim()) : null,
      startDate: _start == null ? null : DateTime(_start!.year, _start!.month, _start!.day),
      nextRenewal: DateTime(_renewal.year, _renewal.month, _renewal.day),
      isTrial: _trial,
      trialEnd: _trialEnd == null
          ? null
          : DateTime(_trialEnd!.year, _trialEnd!.month, _trialEnd!.day),
      autoRenew: _autoRenew,
      cancelUrl: _blankToNull(_cancel.text),
      manageUrl: _blankToNull(_manage.text),
      notes: _notes.text.trim(),
      reminderDays: reminders,
    );
    await StoreScope.of(context).saveSubscription(sub);
    if (mounted) Navigator.of(context).pop();
  }

  String? _blankToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this subscription?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !mounted || _id == null) return;
    await StoreScope.of(context).deleteSubscription(_id!);
    if (mounted) Navigator.of(context).pop();
  }
}
