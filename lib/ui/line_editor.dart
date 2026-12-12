import 'package:material_ui/material_ui.dart';

import '../data/ids.dart';
import '../logic/date_math.dart';
import '../logic/format.dart';
import '../logic/reminder_planner.dart';
import '../models/records.dart';
import '../data/app_store.dart';
import 'links.dart';
import 'permission_cards.dart';
import 'store_scope.dart';
import 'widgets.dart';

class LineEditorPage extends StatefulWidget {
  const LineEditorPage({super.key, this.lineId});

  final String? lineId;

  @override
  State<LineEditorPage> createState() => _LineEditorPageState();
}

class _LineEditorPageState extends State<LineEditorPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _phone;
  late final TextEditingController _plan;
  late final TextEditingController _price;
  late final TextEditingController _currency;
  late final TextEditingController _customDays;
  late final TextEditingController _balance;
  late final TextEditingController _minutes;
  late final TextEditingController _data;
  late final TextEditingController _mixes;
  late final TextEditingController _used;
  late final TextEditingController _notes;
  late final TextEditingController _reminders;
  late Carrier _carrier;
  late BillingCycle _cycle;
  late DateTime _renewal;
  late bool _autoRenew;
  late bool _defaultReminders;
  late String _dataUnit;
  late String _usedUnit;
  String? _id;
  String? _raw;
  String? _error;
  DateTime? _refreshed;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _phone = TextEditingController();
    _plan = TextEditingController();
    _price = TextEditingController(text: '0');
    _currency = TextEditingController(text: 'EGP');
    _customDays = TextEditingController(text: '30');
    _balance = TextEditingController();
    _minutes = TextEditingController();
    _data = TextEditingController();
    _mixes = TextEditingController();
    _used = TextEditingController();
    _notes = TextEditingController();
    _reminders = TextEditingController();
    _carrier = Carrier.vodafone;
    _cycle = BillingCycle.monthly;
    _renewal = addMonths(DateTime.now(), 1);
    _autoRenew = true;
    _defaultReminders = true;
    _dataUnit = 'MB';
    _usedUnit = 'MB';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    final existing = _find();
    if (existing != null) {
      _id = existing.id;
      _carrier = existing.carrier;
      _phone.text = existing.phoneNumber;
      _plan.text = existing.planName;
      _price.text = trimNumber(existing.price);
      _currency.text = existing.currency;
      _cycle = existing.cycle;
      _customDays.text = '${existing.customDays ?? 30}';
      _renewal = existing.renewalDate;
      _autoRenew = existing.autoRenew;
      _notes.text = existing.notes;
      _defaultReminders = existing.reminderDays == null;
      _reminders.text = (existing.reminderDays ?? const <int>[]).join(', ');
      _balance.text = _text(existing.balance);
      _minutes.text = _text(existing.remainingMinutes);
      _mixes.text = _text(existing.remainingMixes);
      _loadSize(existing.remainingDataMb, _data, (unit) => _dataUnit = unit);
      _loadSize(existing.dataUsedMb, _used, (unit) => _usedUnit = unit);
      _raw = existing.lastUssdRaw;
      _error = existing.lastRefreshError;
      _refreshed = existing.lastRefreshedAt;
    }
    _ready = true;
  }

  MobileLine? _find() {
    final id = widget.lineId;
    if (id == null) return null;
    for (final line in StoreScope.of(context).lines) {
      if (line.id == id) return line;
    }
    return null;
  }

  String _text(double? value) => value == null ? '' : trimNumber(value);

  void _loadSize(
    double? megabytes,
    TextEditingController controller,
    void Function(String unit) setUnit,
  ) {
    if (megabytes == null) {
      controller.text = '';
      setUnit('MB');
      return;
    }
    if (megabytes >= 1024) {
      controller.text = trimNumber(megabytes / 1024);
      setUnit('GB');
    } else {
      controller.text = trimNumber(megabytes);
      setUnit('MB');
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _phone,
      _plan,
      _price,
      _currency,
      _customDays,
      _balance,
      _minutes,
      _data,
      _mixes,
      _used,
      _notes,
      _reminders,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.lineId == null ? 'Add line' : 'Edit line')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            const PermissionCards(),
            DropdownButtonFormField<Carrier>(
              initialValue: _carrier,
              decoration: const InputDecoration(labelText: 'Carrier'),
              items: [
                for (final carrier in Carrier.values)
                  DropdownMenuItem(value: carrier, child: Text(carrier.longLabel)),
              ],
              onChanged: (value) => setState(() => _carrier = value ?? _carrier),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '01xxxxxxxxx',
              ),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Enter the number' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _plan,
              decoration: const InputDecoration(labelText: 'Plan name'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Enter the plan' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Price'),
                    validator: (value) => _money(value) == null ? 'Enter a price' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _currency,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Currency',
                      helperText: 'EGP, USD, or any code',
                    ),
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
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Renewal date'),
              subtitle: Text(shortDate(_renewal)),
              trailing: const Icon(Icons.calendar_today_outlined),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _renewal,
                  firstDate: DateTime(DateTime.now().year - 5),
                  lastDate: DateTime(DateTime.now().year + 15),
                );
                if (picked != null) setState(() => _renewal = picked);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-renew'),
              value: _autoRenew,
              onChanged: (value) => setState(() => _autoRenew = value),
            ),
            const SectionLabel('READINGS'),
            const Text(
              'Leave a field blank if you do not know it. Refresh fills what it can and keeps the rest.',
              style: TextStyle(color: Color(0xFF6E655C)),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _balance,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Balance (${_currency.text.trim()})'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _minutes,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Remaining minutes'),
            ),
            const SizedBox(height: 12),
            _sizeField('Remaining data', _data, _dataUnit, (unit) => setState(() => _dataUnit = unit)),
            const SizedBox(height: 12),
            TextFormField(
              controller: _mixes,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Remaining mixes'),
            ),
            const SizedBox(height: 12),
            _sizeField(
              'Data used this cycle',
              _used,
              _usedUnit,
              (unit) => setState(() => _usedUnit = unit),
            ),
            if (_refreshed != null) ...[
              const SizedBox(height: 8),
              Text(
                'Last refresh ${shortDateTime(_refreshed!)}',
                style: const TextStyle(color: Color(0xFF6E655C)),
              ),
            ],
            if (displayableError(_error) != null) ...[
              const SizedBox(height: 8),
              DismissibleBanner(
                key: ValueKey('err-${_error.hashCode}'),
                message: displayableError(_error)!,
                onDismiss: () {
                  _error = null;
                  final id = _id;
                  if (id != null) StoreScope.of(context).clearLineError(id);
                },
              ),
            ],
            if (_raw != null && _raw!.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Last carrier reply'),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(_raw!),
                  ),
                ],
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
            if (widget.lineId != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: _delete, child: const Text('Delete line')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sizeField(
    String label,
    TextEditingController controller,
    String unit,
    ValueChanged<String> onUnit,
  ) {
    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: label),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 110,
          child: DropdownButtonFormField<String>(
            initialValue: unit,
            decoration: const InputDecoration(labelText: 'Unit'),
            items: const [
              DropdownMenuItem(value: 'MB', child: Text('MB')),
              DropdownMenuItem(value: 'GB', child: Text('GB')),
            ],
            onChanged: (value) {
              if (value != null) onUnit(value);
            },
          ),
        ),
      ],
    );
  }

  double? _optional(String text) {
    final trimmed = text.trim().replaceAll(',', '.');
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  double? _money(String? text) {
    final value = _optional(text ?? '');
    if (value == null || value < 0) return null;
    if ((text ?? '').trim().isEmpty) return 0;
    return value;
  }

  double? _size(TextEditingController controller, String unit) {
    final value = _optional(controller.text);
    if (value == null) return null;
    return unit == 'GB' ? value * 1024 : value;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final balance = _optional(_balance.text);
    final minutes = _optional(_minutes.text);
    final mixes = _optional(_mixes.text);
    if (_balance.text.trim().isNotEmpty && balance == null) {
      toast(context, 'Balance must be a number.');
      return;
    }
    List<int>? reminders;
    if (!_defaultReminders) {
      reminders = parseReminderDays(_reminders.text);
      if (reminders.isEmpty) reminders = const [3];
    }
    final currency = _currency.text.trim().toUpperCase();
    final line = MobileLine(
      id: _id ?? newId(),
      carrier: _carrier,
      phoneNumber: _phone.text.trim(),
      planName: _plan.text.trim(),
      renewalDate: DateTime(_renewal.year, _renewal.month, _renewal.day),
      price: _money(_price.text) ?? 0,
      currency: currency.isEmpty ? 'EGP' : currency,
      cycle: _cycle,
      customDays: _cycle == BillingCycle.custom ? int.parse(_customDays.text.trim()) : null,
      balance: balance,
      remainingMinutes: minutes,
      remainingDataMb: _size(_data, _dataUnit),
      remainingMixes: mixes,
      dataUsedMb: _size(_used, _usedUnit),
      lastRefreshedAt: _refreshed,
      lastUssdRaw: _raw,
      lastRefreshError: _error,
      notes: _notes.text.trim(),
      reminderDays: reminders,
      autoRenew: _autoRenew,
    );
    await StoreScope.of(context).saveLine(line);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this line?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !mounted || _id == null) return;
    await StoreScope.of(context).deleteLine(_id!);
    if (mounted) Navigator.of(context).pop();
  }
}
