import 'dart:async';
import 'package:material_ui/material_ui.dart';

import '../logic/format.dart';
import 'theme.dart';

class PaperCard extends StatelessWidget {
  const PaperCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: rule),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

class DaysChip extends StatelessWidget {
  const DaysChip({super.key, required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final colors = daysColors(days);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        daysLabel(days),
        style: TextStyle(
          color: colors.fg,
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: Color(0xFF6E655C),
        ),
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6E655C))),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Returns whether to dial, and whether to hide this warning next time.
Future<({bool go, bool skipNext})> confirmUssdChoice(BuildContext context) async {
  final skip = ValueNotifier(false);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        title: const Text('Refresh from the carrier?'),
        content: ValueListenableBuilder(
          valueListenable: skip,
          builder: (context, value, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'This dials the USSD codes in Settings. Some codes are billed. Vodafone lists 20 piasters for a balance check. If the carrier does not answer, the numbers you already saved stay, and you can type corrections by hand.',
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: value,
                  onChanged: (next) => skip.value = next ?? false,
                  title: const Text("Don't ask again"),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Refresh'),
          ),
        ],
      );
    },
  );
  final result = (go: ok == true, skipNext: skip.value);
  skip.dispose();
  return result;
}

// ---- appended widgets ----

/// A message with an X button. It hides itself after [duration] and calls
/// [onDismiss] so the owner can forget the message too.
class DismissibleBanner extends StatefulWidget {
  const DismissibleBanner({
    super.key,
    required this.message,
    this.onDismiss,
    this.action,
    this.isError = true,
    this.duration = const Duration(seconds: 8),
  });

  final String message;
  final VoidCallback? onDismiss;
  final Widget? action;
  final bool isError;
  final Duration duration;

  @override
  State<DismissibleBanner> createState() => _DismissibleBannerState();
}

class _DismissibleBannerState extends State<DismissibleBanner> {
  Timer? _timer;
  var _visible = true;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(DismissibleBanner old) {
    super.didUpdateWidget(old);
    if (old.message != widget.message) {
      _visible = true;
      _start();
    }
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer(widget.duration, _dismiss);
  }

  void _dismiss() {
    _timer?.cancel();
    if (!mounted || !_visible) return;
    setState(() => _visible = false);
    widget.onDismiss?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final background = widget.isError ? overdueSoft : greenSoft;
    final foreground = widget.isError ? overdue : green;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.message,
                      style: TextStyle(color: foreground, fontSize: 14),
                    ),
                    if (widget.action != null) ...[
                      const SizedBox(height: 6),
                      widget.action!,
                    ],
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss',
              onPressed: _dismiss,
              icon: Icon(Icons.close, color: foreground, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

/// Friendly placeholder for a list with nothing in it yet.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return PaperCard(
      child: Column(
        children: [
          const SizedBox(height: 8),
          Icon(icon, size: 40, color: green),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Fraunces',
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF6E655C)),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 14),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
