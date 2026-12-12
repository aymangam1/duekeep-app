import '../models/records.dart';
import 'ids.dart';

/// Providers every fresh install starts with. They are ordinary records:
/// edit or delete any of them on the Providers screen. They hold no personal
/// data.
List<ProviderRecord> defaultProviders() {
  ProviderRecord make(String name, String url, SubCategory category) =>
      ProviderRecord(id: newId(), name: name, url: url, category: category);
  return [
    make('ChatGPT', 'https://chatgpt.com/#settings', SubCategory.ai),
    make('Claude', 'https://claude.ai/settings/billing', SubCategory.ai),
    make('Cursor', 'https://cursor.com/dashboard', SubCategory.ai),
    make('Grok', 'https://x.com/settings/premium', SubCategory.ai),
    make('Gemini', 'https://one.google.com/settings', SubCategory.ai),
    make('GoDaddy', 'https://account.godaddy.com/subscriptions', SubCategory.domain),
    make('Hostinger', 'https://hpanel.hostinger.com/billing', SubCategory.hosting),
  ];
}

/// Ids of the two example subscriptions that 1.0.0 and 1.0.1 created on first
/// launch. 1.0.2 removes them if they were never edited.
const legacySeedIds = ['seed-nezam-co', 'seed-meta-verified'];
