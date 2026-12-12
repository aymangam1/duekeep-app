import 'package:material_ui/material_ui.dart';

import '../data/ids.dart';
import '../models/records.dart';
import 'links.dart';
import 'store_scope.dart';
import 'widgets.dart';

/// Lists the saved providers. Add, edit and delete them here, then pick them
/// when you add a subscription.
class ProvidersPage extends StatelessWidget {
  const ProvidersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = store.providers;
        return Scaffold(
          appBar: AppBar(title: const Text('Providers')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _open(context, null),
            icon: const Icon(Icons.add),
            label: const Text('Add provider'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              const Text(
                'Where you pay for things. Each provider has the page where you manage or cancel. Pick one when you add a subscription.',
                style: TextStyle(color: Color(0xFF6E655C)),
              ),
              const SizedBox(height: 16),
              if (items.isEmpty)
                EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'No providers yet',
                  message:
                      'Add the places you pay, such as a domain registrar or an AI service, with the link to manage them.',
                  actionLabel: 'Add a provider',
                  onAction: () => _open(context, null),
                )
              else
                for (final provider in items) ...[
                  PaperCard(
                    onTap: () => _open(context, provider.id),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (provider.category != null)
                                Text(
                                  provider.category!.label,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6E655C),
                                  ),
                                ),
                              Text(
                                provider.name,
                                style: const TextStyle(
                                  fontFamily: 'Fraunces',
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (provider.url.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  provider.url,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF6E655C),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete provider',
                          onPressed: () => confirmDeleteProvider(context, provider),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        );
      },
    );
  }

  void _open(BuildContext context, String? id) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ProviderEditorPage(providerId: id)),
    );
  }
}

Future<bool> confirmDeleteProvider(
  BuildContext context,
  ProviderRecord provider,
) async {
  final store = StoreScope.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Delete ${provider.name}?'),
      content: const Text(
        'Subscriptions that use it keep working. They just stop being linked to a saved provider.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (yes != true) return false;
  await store.deleteProvider(provider.id);
  return true;
}

class ProviderEditorPage extends StatefulWidget {
  const ProviderEditorPage({super.key, this.providerId});

  final String? providerId;

  @override
  State<ProviderEditorPage> createState() => _ProviderEditorPageState();
}

class _ProviderEditorPageState extends State<ProviderEditorPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _url = TextEditingController();
  SubCategory? _category;
  ProviderRecord? _existing;
  var _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final id = widget.providerId;
    if (id == null) return;
    for (final item in StoreScope.of(context).providers) {
      if (item.id == id) _existing = item;
    }
    final existing = _existing;
    if (existing != null) {
      _name.text = existing.name;
      _url.text = existing.url;
      _category = existing.category;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_existing == null ? 'Add provider' : 'Edit provider'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return 'Enter a name';
                if (store.providerNameTaken(text, exceptId: _existing?.id)) {
                  return 'You already have a provider with this name';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Manage or cancel page URL',
                hintText: 'https://',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final uri = Uri.tryParse(text);
                if (uri == null ||
                    (uri.scheme != 'http' && uri.scheme != 'https') ||
                    uri.host.isEmpty) {
                  return 'Use an http or https link';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<SubCategory?>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category (optional)'),
              items: [
                const DropdownMenuItem<SubCategory?>(
                  value: null,
                  child: Text('None'),
                ),
                for (final category in SubCategory.values)
                  DropdownMenuItem<SubCategory?>(
                    value: category,
                    child: Text(category.label),
                  ),
              ],
              onChanged: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: _save, child: const Text('Save')),
            if (_existing != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  final deleted = await confirmDeleteProvider(context, _existing!);
                  if (deleted && context.mounted) Navigator.of(context).pop();
                },
                child: const Text('Delete provider'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = StoreScope.of(context);
    final record = ProviderRecord(
      id: _existing?.id ?? newId(),
      name: _name.text.trim(),
      url: _url.text.trim(),
      category: _category,
    );
    await store.saveProvider(record);
    if (!mounted) return;
    toast(context, 'Provider saved.');
    Navigator.of(context).pop(record.name);
  }
}
