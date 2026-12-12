import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../platform/device_bridge.dart';
import 'store_scope.dart';
import 'widgets.dart';

/// Shown where lines are used. Each card explains what is off and has the
/// button that fixes it. Each has an X and hides itself after about 8 seconds.
/// It comes back after the next refresh if the permission is still missing.
class PermissionCards extends StatelessWidget {
  const PermissionCards({super.key, this.visit = 0});

  /// Changes each time the screen holding the cards is opened, so they show
  /// (and time out) from that moment rather than from app start.
  final int visit;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final permissions = store.permissions;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!permissions.callPhone)
              DismissibleBanner(
                key: ValueKey('phone-card-${store.refreshCount}-$visit'),
                message: phonePermissionMessage,
                action: Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: () => grantPhonePermission(context),
                    child: const Text('Grant permission'),
                  ),
                ),
              ),
            if (!permissions.usage)
              DismissibleBanner(
                key: ValueKey('usage-card-${store.refreshCount}-$visit'),
                message: usageAccessMessage,
                action: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: store.openUsageSettings,
                    child: const Text('Open usage access settings'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

Future<void> grantPhonePermission(BuildContext context) async {
  final store = StoreScope.of(context);
  final outcome = await store.requestPhonePermission();
  if (outcome == PermissionOutcome.denied && context.mounted) {
    toastNote(context, 'Phone permission was not granted.');
  }
}

void toastNote(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        showCloseIcon: true,
        duration: const Duration(seconds: 8),
      ),
    );
}
