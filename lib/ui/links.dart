import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> openExternal(BuildContext context, String? url) async {
  final text = url?.trim() ?? '';
  final uri = Uri.tryParse(text);
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
    toast(context, 'Add an http or https link first.');
    return;
  }
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) toast(context, 'Could not open $text');
}

/// A message at the bottom of the screen with an X button. It goes away on
/// its own after about 8 seconds.
void toast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        showCloseIcon: true,
        duration: const Duration(seconds: 8),
      ),
    );
}
