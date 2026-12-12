import 'package:material_ui/material_ui.dart';

import 'data/app_store.dart';
import 'platform/device_bridge.dart';
import 'services/notification_service.dart';
import 'ui/shell.dart';
import 'ui/store_scope.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(reminders: await _openReminders());
  try {
    await store.load();
  } catch (error) {
    store.startupError = error.toString();
  }
  runApp(DuekeepApp(store: store));
}

Future<ReminderSink> _openReminders() async {
  final reminders = NotificationService();
  try {
    await reminders.init();
    return reminders;
  } catch (_) {
    return NoopReminders();
  }
}

@pragma('vm:entry-point')
Future<void> backgroundRefresh() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(reminders: await _openReminders());
  var ok = false;
  try {
    await store.load();
    if (store.settings.periodicRefresh) {
      await store.refreshAllLines();
    }
    ok = true;
  } catch (_) {
    ok = false;
  }
  try {
    await DeviceBridge.finishBackground(ok);
  } catch (_) {}
}

class DuekeepApp extends StatelessWidget {
  const DuekeepApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return StoreScope(
      store: store,
      child: MaterialApp(
        title: 'Duekeep',
        debugShowCheckedModeBanner: false,
        theme: duekeepTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
