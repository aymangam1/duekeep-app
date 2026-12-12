import 'package:material_ui/material_ui.dart';

import 'dashboard_page.dart';
import 'line_editor.dart';
import 'widgets.dart';
import 'lines_page.dart';
import 'store_scope.dart';
import 'sub_editor.dart';
import 'subs_page.dart';
import 'settings_page.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  var _index = 0;
  var _linesVisits = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      StoreScope.of(context).reloadPermissions();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                final notice = store.startupError;
                if (notice == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: DismissibleBanner(
                    key: ValueKey(notice),
                    message: notice,
                    onDismiss: store.dismissNotice,
                  ),
                );
              },
            ),
            Expanded(
              child: IndexedStack(
                index: _index,
                children: [
                  const DashboardPage(),
                  LinesPage(visit: _linesVisits),
                  const SubsPage(),
                  const SettingsPage(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: switch (_index) {
        1 => FloatingActionButton.extended(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LineEditorPage()),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Add line'),
        ),
        2 => FloatingActionButton.extended(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SubEditorPage()),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Add'),
        ),
        _ => null,
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() {
          if (index == 1 && _index != 1) _linesVisits++;
          _index = index;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.sim_card_outlined),
            selectedIcon: Icon(Icons.sim_card),
            label: 'Lines',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_repeat_outlined),
            selectedIcon: Icon(Icons.event_repeat),
            label: 'Subscriptions',
          ),
          NavigationDestination(icon: Icon(Icons.tune), label: 'Settings'),
        ],
      ),
    );
  }
}
