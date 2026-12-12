import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_store.dart';
import '../logic/backup_codec.dart';
import '../logic/reminder_planner.dart';
import '../logic/ussd_codes.dart';
import '../models/records.dart';
import 'links.dart';
import 'permission_cards.dart';
import 'providers_page.dart';
import 'store_scope.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _days = TextEditingController();
  final _codes = <Carrier, Map<String, TextEditingController>>{};
  var _hour = 9;
  var _minute = 0;
  var _periodic = false;
  var _hours = 24;
  var _filled = false;

  @override
  void initState() {
    super.initState();
    for (final carrier in Carrier.values) {
      _codes[carrier] = {
        for (final key in ['balance', 'minutes', 'data', 'mixes'])
          key: TextEditingController(),
      };
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _fill(StoreScope.of(context).settings);
    _filled = true;
  }

  void _fill(AppSettings settings) {
    _days.text = settings.defaultReminderDays.join(', ');
    _hour = settings.reminderHour;
    _minute = settings.reminderMinute;
    _periodic = settings.periodicRefresh;
    _hours = settings.periodicHours;
    for (final carrier in Carrier.values) {
      final set = settings.ussd[carrier] ?? defaultCodesFor(carrier);
      _codes[carrier]!['balance']!.text = set.balance;
      _codes[carrier]!['minutes']!.text = set.minutes;
      _codes[carrier]!['data']!.text = set.data;
      _codes[carrier]!['mixes']!.text = set.mixes;
    }
  }

  @override
  void dispose() {
    _days.dispose();
    for (final fields in _codes.values) {
      for (final controller in fields.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final permissions = store.permissions;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text('Settings', style: displayStyle()),
            const SizedBox(height: 6),
            const Text(
              'Everything stays on this phone. There is no account.',
              style: TextStyle(color: Color(0xFF6E655C)),
            ),
            const SectionLabel('PROVIDERS'),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Manage providers'),
              subtitle: const Text(
                'The places you pay, with their manage or cancel links.',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProvidersPage()),
                );
              },
            ),
            const SectionLabel('REMINDERS'),
            TextField(
              controller: _days,
              decoration: const InputDecoration(
                labelText: 'Default days before',
                hintText: '3',
                helperText: 'One number, or several like 7, 3, 1. Each item can override this.',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _numberMenu('Hour', _hour, 24, (value) => setState(() => _hour = value))),
                const SizedBox(width: 12),
                Expanded(
                  child: _numberMenu('Minute', _minute, 60, (value) => setState(() => _minute = value), step: 15),
                ),
              ],
            ),
            const SectionLabel('CARRIER REFRESH'),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Periodic refresh'),
              subtitle: const Text(
                'Dials USSD in the background on a schedule. Carriers and phone makers often block that, and some codes are billed. The refresh button is the reliable path.',
              ),
              value: _periodic,
              onChanged: (value) => setState(() => _periodic = value),
            ),
            if (_periodic)
              Wrap(
                spacing: 8,
                children: [
                  for (final hours in [12, 24, 48])
                    ChoiceChip(
                      label: Text('Every $hours h'),
                      selected: _hours == hours,
                      onSelected: (_) => setState(() => _hours = hours),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _save, child: const Text('Save settings')),
            const SectionLabel('USSD CODES'),
            const Text(
              'Codes change. Egyptian pages sometimes print them backwards because of right-to-left text, so *868*1# can appear as #1*868*.',
              style: TextStyle(color: Color(0xFF6E655C)),
            ),
            for (final carrier in Carrier.values)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(carrier.longLabel),
                children: [
                  Text(ussdHint(carrier), style: const TextStyle(color: Color(0xFF6E655C))),
                  const SizedBox(height: 8),
                  _codeField(carrier, 'balance', 'Balance code'),
                  _codeField(carrier, 'minutes', 'Minutes code'),
                  _codeField(carrier, 'data', 'Data code'),
                  _codeField(carrier, 'mixes', 'Mixes code'),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () {
                        final defaults = defaultCodesFor(carrier);
                        setState(() {
                          _codes[carrier]!['balance']!.text = defaults.balance;
                          _codes[carrier]!['minutes']!.text = defaults.minutes;
                          _codes[carrier]!['data']!.text = defaults.data;
                          _codes[carrier]!['mixes']!.text = defaults.mixes;
                        });
                      },
                      child: const Text('Reset these codes'),
                    ),
                  ),
                ],
              ),
            const SectionLabel('PERMISSIONS'),
            _perm(
              'Phone',
              permissions.callPhone,
              'Needed to dial USSD and, when the system allows it, tell SIMs apart.',
              () => grantPhonePermission(context),
              buttonLabel: 'Grant permission',
            ),
            _perm(
              'Notifications',
              permissions.notifications,
              'Needed to remind you before a renewal, expiry, or trial end.',
              () => store.requestNotifications(),
            ),
            _perm(
              'Exact alarms',
              permissions.exactAlarm,
              'Needed so a reminder fires at the hour you chose. Without it, Android may delay the alert. Scheduled reminders are restored after a reboot.',
              () => store.requestExactAlarms(),
            ),
            _perm(
              'Usage access',
              permissions.usage,
              'Needed to read how much mobile data this phone used in the current cycle. It is not the carrier\'s remaining bundle.',
              () => store.openUsageSettings(),
              buttonLabel: 'Open settings',
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => store.openApplicationSettings(),
              child: const Text('Open system settings'),
            ),
            const SectionLabel('BACKUP'),
            FilledButton(onPressed: () => _export(store), child: const Text('Export JSON')),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: () => _import(store), child: const Text('Import JSON')),
            const SizedBox(height: 8),
            const Text(
              'Import replaces the lines, subscriptions, and settings on this phone.',
              style: TextStyle(color: Color(0xFF6E655C), fontSize: 13),
            ),
          ],
        );
      },
    );
  }

  Widget _codeField(Carrier carrier, String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: _codes[carrier]![key],
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  Widget _numberMenu(
    String label,
    int selected,
    int count,
    ValueChanged<int> onChanged, {
    int step = 1,
  }) {
    final values = [for (var i = 0; i < count; i += step) i];
    return DropdownButtonFormField<int>(
      initialValue: values.contains(selected) ? selected : values.first,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final value in values)
          DropdownMenuItem(value: value, child: Text(value.toString().padLeft(2, '0'))),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    );
  }

  Widget _perm(
    String title,
    bool granted,
    String why,
    VoidCallback onPressed, {
    String buttonLabel = 'Turn on',
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(why),
      trailing: granted
          ? const Text('On')
          : OutlinedButton(onPressed: onPressed, child: Text(buttonLabel)),
      onTap: granted ? null : onPressed,
    );
  }

  Future<void> _save() async {
    final store = StoreScope.of(context);
    List<int> days;
    try {
      days = parseReminderDays(_days.text);
    } on FormatException catch (error) {
      toast(context, error.message);
      return;
    }
    if (days.isEmpty) days = const [3];
    final ussd = <Carrier, UssdCodeSet>{
      for (final carrier in Carrier.values)
        carrier: UssdCodeSet(
          balance: _codes[carrier]!['balance']!.text,
          minutes: _codes[carrier]!['minutes']!.text,
          data: _codes[carrier]!['data']!.text,
          mixes: _codes[carrier]!['mixes']!.text,
        ),
    };
    await store.saveSettings(
      store.settings.copyWith(
        defaultReminderDays: days,
        reminderHour: _hour,
        reminderMinute: _minute,
        periodicRefresh: _periodic,
        periodicHours: _hours,
        ussd: ussd,
      ),
    );
    if (mounted) toast(context, 'Settings saved.');
  }

  Future<void> _export(AppStore store) async {
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/duekeep-backup-${dateOnlyString(DateTime.now())}.json',
    );
    await file.writeAsString(store.exportJson());
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'Duekeep backup'),
    );
  }

  Future<void> _import(AppStore store) async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Import Duekeep backup',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null || !mounted) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace everything on this phone?'),
        content: const Text('The current lines, subscriptions, and settings will be replaced by this file.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Import')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      final bytes = await picked.xFile.readAsBytes();
      final bundle = BackupBundle.decode(utf8.decode(bytes));
      await store.importBundle(bundle);
      if (!mounted) return;
      setState(() => _fill(store.settings));
      toast(context, 'Backup imported.');
    } on FormatException catch (error) {
      if (mounted) toast(context, error.message);
    } catch (error) {
      if (mounted) toast(context, 'Could not read that file.');
    }
  }
}
