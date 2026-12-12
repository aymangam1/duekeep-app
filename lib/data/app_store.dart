import 'package:flutter/foundation.dart';

import '../logic/backup_codec.dart';
import '../logic/date_math.dart';
import '../logic/reminder_planner.dart';
import '../logic/ussd_codes.dart';
import '../logic/ussd_parser.dart';
import '../logic/format.dart';
import '../models/records.dart';
import '../platform/device_bridge.dart';
import '../services/notification_service.dart';
import 'app_database.dart';
import 'seed.dart';

const phonePermissionMessage =
    'Phone permission is required to dial USSD. Grant it so Refresh can read your balance, or type the values by hand.';
const usageAccessMessage =
    "Usage access is off, so data used this cycle can't be read. Turn it on for Duekeep in the system settings.";

/// The part of a stored refresh error worth showing as a message. The two
/// permission problems have their own cards with buttons, so they are left out.
String? displayableError(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  final parts = [
    for (final part in raw.split('\n'))
      if (part.trim().isNotEmpty &&
          part != phonePermissionMessage &&
          part != usageAccessMessage &&
          !part.startsWith('Phone permission is required'))
        part,
  ];
  return parts.isEmpty ? null : parts.join('\n');
}

class AppStore extends ChangeNotifier {
  AppStore({
    required this._reminders,
    DeviceBridge? bridge,
    this._database,
  }) : _bridge = bridge ?? DeviceBridge();

  final ReminderSink _reminders;
  final DeviceBridge _bridge;
  AppDatabase? _database;

  List<MobileLine> lines = [];
  List<TrackedSub> subscriptions = [];
  List<ProviderRecord> providers = [];
  AppSettings settings = AppSettings.initial();
  DevicePermissions permissions = DevicePermissions.unknown;
  bool refreshing = false;

  /// Counts finished refreshes. Warning cards use it to reappear after one.
  int refreshCount = 0;
  String? startupError;

  Future<void> load() async {
    final database = _database ?? await AppDatabase.open();
    _database = database;
    lines = await database.lines();
    subscriptions = await database.subscriptions();
    settings = await database.settings();
    providers = await database.providers();
    if (await database.flag('providers_seeded') != '1') {
      if (providers.isEmpty) {
        for (final provider in defaultProviders()) {
          await database.upsertProvider(provider);
        }
        providers = await database.providers();
      }
      await database.setFlag('providers_seeded', '1');
    }
    try {
      await _reschedule();
    } catch (error) {
      startupError ??= error.toString();
    }
    try {
      await reloadPermissions();
    } catch (error) {
      permissions = DevicePermissions.unknown;
      startupError ??= error.toString();
    }
    try {
      await _bridge.setPeriodicRefresh(
        enabled: settings.periodicRefresh,
        hours: settings.periodicHours,
      );
    } catch (error) {
      // The toggle still reflects the saved choice. The next save retries.
      startupError ??= error.toString();
    }
    notifyListeners();
  }

  /// Asks Android for the phone permission. When Android will no longer show
  /// the dialog, opens this app's system settings page instead.
  Future<PermissionOutcome> requestPhonePermission() async {
    var outcome = PermissionOutcome.denied;
    try {
      outcome = await _bridge.requestPhone();
    } on DeviceException catch (error) {
      startupError = error.message;
    }
    await reloadPermissions();
    if (outcome == PermissionOutcome.permanentlyDenied) {
      startupError =
          'Android will not ask again. In the settings page that just opened, choose Permissions, then Phone, then Allow.';
      await openApplicationSettings();
    }
    notifyListeners();
    return outcome;
  }

  void dismissNotice() {
    if (startupError == null) return;
    startupError = null;
    notifyListeners();
  }

  Future<void> clearLineError(String id) async {
    final index = lines.indexWhere((line) => line.id == id);
    if (index < 0) return;
    final line = lines[index];
    if (line.lastRefreshError == null || line.lastRefreshError!.isEmpty) return;
    final updated = line.copyWith(clearRefreshError: true);
    lines[index] = updated;
    await _database!.upsertLine(updated);
    notifyListeners();
  }

  bool providerNameTaken(String name, {String? exceptId}) {
    final key = name.trim().toLowerCase();
    return providers.any(
      (item) => item.id != exceptId && item.name.trim().toLowerCase() == key,
    );
  }

  ProviderRecord? providerNamed(String name) {
    final key = name.trim().toLowerCase();
    for (final item in providers) {
      if (item.name.trim().toLowerCase() == key) return item;
    }
    return null;
  }

  /// Saves a provider. Renaming one renames it on the subscriptions that use
  /// it, so they keep pointing at the same provider.
  Future<void> saveProvider(ProviderRecord provider) async {
    final index = providers.indexWhere((item) => item.id == provider.id);
    final previous = index >= 0 ? providers[index] : null;
    if (previous != null) {
      providers[index] = provider;
    } else {
      providers = [...providers, provider];
    }
    providers.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    await _database!.upsertProvider(provider);
    if (previous != null && previous.name != provider.name) {
      for (var i = 0; i < subscriptions.length; i++) {
        final sub = subscriptions[i];
        if (sub.provider.trim().toLowerCase() ==
            previous.name.trim().toLowerCase()) {
          subscriptions[i] = sub.copyWith(provider: provider.name);
          await _database!.upsertSubscription(subscriptions[i]);
        }
      }
    }
    notifyListeners();
  }

  /// Deleting a provider leaves its subscriptions untouched: they keep the
  /// provider name as plain text and their links.
  Future<void> deleteProvider(String id) async {
    providers = [for (final item in providers) if (item.id != id) item];
    await _database!.deleteProvider(id);
    notifyListeners();
  }

  Future<void> requestNotifications() async {
    try {
      await _reminders.requestNotifications();
    } catch (error) {
      startupError = error.toString();
    }
    await reloadPermissions();
  }

  Future<void> requestExactAlarms() async {
    try {
      await _reminders.requestExactAlarms();
    } catch (error) {
      startupError = error.toString();
    }
    await reloadPermissions();
  }

  Future<void> openUsageSettings() async {
    try {
      await _bridge.openUsageSettings();
    } on DeviceException catch (error) {
      startupError = error.message;
      notifyListeners();
    }
  }

  Future<void> openApplicationSettings() async {
    try {
      await _bridge.openAppSettings();
    } on DeviceException catch (error) {
      startupError = error.message;
      notifyListeners();
    }
  }

  Future<void> reloadPermissions() async {
    try {
      permissions = await _bridge.permissions();
    } catch (_) {
      permissions = DevicePermissions.unknown;
    }
    notifyListeners();
  }

  Future<void> saveLine(MobileLine line) async {
    final index = lines.indexWhere((item) => item.id == line.id);
    if (index >= 0) {
      lines[index] = line;
    } else {
      lines = [...lines, line];
    }
    await _database!.upsertLine(line);
    await _reschedule();
    notifyListeners();
  }

  Future<void> deleteLine(String id) async {
    lines = [for (final line in lines) if (line.id != id) line];
    await _database!.deleteLine(id);
    await _reschedule();
    notifyListeners();
  }

  Future<void> saveSubscription(TrackedSub sub) async {
    final index = subscriptions.indexWhere((item) => item.id == sub.id);
    if (index >= 0) {
      subscriptions[index] = sub;
    } else {
      subscriptions = [...subscriptions, sub];
    }
    await _database!.upsertSubscription(sub);
    await _reschedule();
    notifyListeners();
  }

  Future<void> deleteSubscription(String id) async {
    subscriptions = [for (final sub in subscriptions) if (sub.id != id) sub];
    await _database!.deleteSubscription(id);
    await _reschedule();
    notifyListeners();
  }

  Future<void> markLineRenewed(String id) async {
    final line = lines.cast<MobileLine?>().firstWhere(
      (item) => item?.id == id,
      orElse: () => null,
    );
    if (line == null || line.cycle == BillingCycle.oneTime) return;
    await saveLine(
      line.copyWith(
        renewalDate: addCycle(
          line.renewalDate,
          line.cycle,
          customDays: line.customDays,
        ),
      ),
    );
  }

  Future<void> markSubscriptionRenewed(String id) async {
    final sub = subscriptions.cast<TrackedSub?>().firstWhere(
      (item) => item?.id == id,
      orElse: () => null,
    );
    if (sub == null || sub.cycle == BillingCycle.oneTime) return;
    final next = addCycle(sub.nextRenewal, sub.cycle, customDays: sub.customDays);
    final trialStillOpen =
        sub.isTrial &&
        sub.trialEnd != null &&
        !sub.trialEnd!.isBefore(DateTime(next.year, next.month, next.day));
    await saveSubscription(
      sub.copyWith(
        nextRenewal: next,
        isTrial: trialStillOpen,
        clearTrialEnd: !trialStillOpen,
      ),
    );
  }

  Future<void> saveSettings(AppSettings next) async {
    settings = next;
    await _database!.saveSettings(next);
    try {
      await _bridge.setPeriodicRefresh(
        enabled: next.periodicRefresh,
        hours: next.periodicHours,
      );
    } on DeviceException catch (error) {
      startupError = error.message;
    }
    await _reschedule();
    notifyListeners();
  }

  String exportJson() {
    return BackupBundle(
      exportedAt: DateTime.now(),
      settings: settings,
      lines: lines,
      subscriptions: subscriptions,
      providers: providers,
    ).encode();
  }

  Future<void> importBundle(BackupBundle bundle) async {
    lines = [...bundle.lines];
    subscriptions = [...bundle.subscriptions];
    settings = bundle.settings;
    if (bundle.providers != null) providers = [...bundle.providers!];
    await _database!.replaceAll(
      lines: lines,
      subscriptions: subscriptions,
      settings: settings,
      providers: bundle.providers,
    );
    try {
      await _bridge.setPeriodicRefresh(
        enabled: settings.periodicRefresh,
        hours: settings.periodicHours,
      );
    } on DeviceException catch (error) {
      startupError = error.message;
    }
    await _reschedule();
    notifyListeners();
  }

  Future<String> refreshLine(String id) {
    return _withRefresh(() => _refreshLine(id));
  }

  Future<String> refreshAllLines() {
    return _withRefresh(() async {
      final summaries = <String>[];
      for (final line in List<MobileLine>.of(lines)) {
        summaries.add(await _refreshLine(line.id));
      }
      if (summaries.isEmpty) return 'Add a line before refreshing.';
      return summaries.join('\n');
    });
  }

  Future<String> _withRefresh(Future<String> Function() action) async {
    if (refreshing) return 'A refresh is already running.';
    refreshing = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  Future<String> _refreshLine(String id) async {
    final index = lines.indexWhere((line) => line.id == id);
    if (index < 0) return 'That line is no longer saved.';
    final line = lines[index];
    final codes = settings.ussd[line.carrier] ?? defaultCodesFor(line.carrier);
    final sequence = codesToRun(codes);
    var snapshot = UssdSnapshot.empty;
    final rawParts = <String>[];
    // A set keeps each message once, however many codes hit the same problem.
    final errors = <String>{};
    await reloadPermissions();
    final canDial = permissions.callPhone;
    if (!canDial) {
      errors.add(phonePermissionMessage);
    } else if (sequence.isEmpty) {
      errors.add('No USSD codes are set for ${line.carrier.label}.');
    }
    for (var i = 0; canDial && i < sequence.length; i++) {
      final code = sequence[i];
      try {
        final reply = await _bridge.sendUssd(code);
        rawParts.add('\$ $code\n$reply');
        snapshot = snapshot.fillFrom(parseUssdReply(reply));
      } on DeviceException catch (error) {
        errors.add(error.message);
        rawParts.add('\$ $code\n${error.message}');
      }
      if (i != sequence.length - 1) {
        await Future<void>.delayed(const Duration(seconds: 2));
      }
    }

    double? usedMb;
    try {
      final start = cycleStart(
        line.renewalDate,
        line.cycle,
        customDays: line.customDays,
      );
      final bytes = await _bridge.mobileDataUsedBytes(start, DateTime.now());
      if (bytes == null) {
        errors.add(usageAccessMessage);
      } else {
        usedMb = bytes / (1024 * 1024);
      }
    } on DeviceException catch (error) {
      errors.add(error.message);
    }

    final updated = line.copyWith(
      balance: snapshot.balance ?? line.balance,
      remainingMinutes: snapshot.minutes ?? line.remainingMinutes,
      remainingDataMb: snapshot.dataMb ?? line.remainingDataMb,
      remainingMixes: snapshot.mixes ?? line.remainingMixes,
      dataUsedMb: usedMb ?? line.dataUsedMb,
      lastRefreshedAt: DateTime.now(),
      lastUssdRaw: rawParts.join('\n\n'),
      lastRefreshError: errors.join('\n'),
      clearRefreshError: errors.isEmpty,
    );
    lines[index] = updated;
    await _database!.upsertLine(updated);
    refreshCount++;
    notifyListeners();

    final found = <String>[
      if (snapshot.balance != null) 'balance',
      if (snapshot.minutes != null) 'minutes',
      if (snapshot.dataMb != null) 'data',
      if (snapshot.mixes != null) 'mixes',
      if (usedMb != null) 'data used',
    ];
    if (errors.isEmpty) {
      if (found.isEmpty) {
        return '${line.carrier.label} answered, but nothing matched. Your saved values were kept. You can type them in.';
      }
      return 'Updated ${found.join(', ')} for ${line.carrier.label}.';
    }
    if (!canDial) {
      return 'Refresh needs the Phone permission. Use the Grant permission button.';
    }
    final kept = found.isEmpty
        ? 'Saved values were kept.'
        : 'Updated ${found.join(', ')}.';
    return '$kept ${errors.first}';
  }

  Future<void> _reschedule() async {
    final plans = <PlannedReminder>[];
    for (final line in lines) {
      final name = line.planName.isEmpty
          ? '${line.carrier.label} line'
          : '${line.carrier.label} ${line.planName}';
      plans.addAll(
        planReminders(
          entityId: line.id,
          entityKind: 'line',
          name: name,
          detail:
              '${line.phoneNumber}. ${priceLabel(line.price, line.currency)} / ${perCycle(line.cycle, line.customDays)}.',
          renewalDate: line.renewalDate,
          trialEnd: null,
          reminderOverride: line.reminderDays,
          defaultOffsets: settings.defaultReminderDays,
          now: DateTime.now(),
          hour: settings.reminderHour,
          minute: settings.reminderMinute,
        ),
      );
    }
    for (final sub in subscriptions) {
      plans.addAll(
        planReminders(
          entityId: sub.id,
          entityKind: 'sub',
          name: sub.name,
          detail:
              '${sub.provider}. ${priceLabel(sub.amount, sub.currency)} / ${perCycle(sub.cycle, sub.customDays)}.',
          renewalDate: sub.nextRenewal,
          trialEnd: sub.isTrial ? sub.trialEnd : null,
          reminderOverride: sub.reminderDays,
          defaultOffsets: settings.defaultReminderDays,
          now: DateTime.now(),
          hour: settings.reminderHour,
          minute: settings.reminderMinute,
        ),
      );
    }
    await _reminders.reschedule(assignUniqueIds(plans));
  }
}
