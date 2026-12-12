import '../models/records.dart';

class UssdCodeSet {
  const UssdCodeSet({
    required this.balance,
    required this.minutes,
    required this.data,
    required this.mixes,
  });

  final String balance;
  final String minutes;
  final String data;
  final String mixes;

  Map<String, String> toJson() => {
    'balance': balance,
    'minutes': minutes,
    'data': data,
    'mixes': mixes,
  };

  factory UssdCodeSet.fromJson(Map<dynamic, dynamic> json) {
    String read(String key) => (json[key] as String?)?.trim() ?? '';
    return UssdCodeSet(
      balance: read('balance'),
      minutes: read('minutes'),
      data: read('data'),
      mixes: read('mixes'),
    );
  }
}

/// Defaults follow the April 2025 My NTRA list published by Masrawy, plus
/// Vodafone's own short-code page.
///
/// Egyptian articles often print a code visually reversed because of RTL, so
/// `#1*868*` on the page is the code you dial as `*868*1#`.
///
/// These change. Every field is editable in Settings.
///
/// Vodafone lists a 20-piaster fee for balance inquiry (`868`). Other codes
/// may be billed too. Duekeep only dials them when you tap Refresh, or when
/// you explicitly turn on periodic refresh.
UssdCodeSet defaultCodesFor(Carrier carrier) {
  return switch (carrier) {
    Carrier.vodafone => const UssdCodeSet(
      balance: '*868*1#',
      minutes: '*555#',
      data: '*555#',
      mixes: '*555#',
    ),
    // e& balance is *555# on a bundle and *888# off a bundle.
    // Consumption is *838# in the NTRA list. *566# is a widely listed data code.
    Carrier.etisalat => const UssdCodeSet(
      balance: '*555#',
      minutes: '*838#',
      data: '*566#',
      mixes: '*838#',
    ),
    Carrier.we => const UssdCodeSet(
      balance: '*550#',
      minutes: '*414#',
      data: '*414#',
      mixes: '*414#',
    ),
    Carrier.orange => const UssdCodeSet(
      balance: '*100#',
      minutes: '*100#',
      data: '*100#',
      mixes: '*100#',
    ),
  };
}

Map<Carrier, UssdCodeSet> defaultUssdCodes() => {
  for (final carrier in Carrier.values) carrier: defaultCodesFor(carrier),
};

/// Runs each distinct code once, balance first, so one reply can fill several
/// fields and a later reply only fills what is still empty.
List<String> codesToRun(UssdCodeSet codes) {
  final seen = <String>{};
  final ordered = <String>[];
  for (final code in [codes.balance, codes.minutes, codes.data, codes.mixes]) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) continue;
    if (seen.add(trimmed)) ordered.add(trimmed);
  }
  return ordered;
}

String ussdHint(Carrier carrier) {
  return switch (carrier) {
    Carrier.vodafone =>
      'Balance is *868*1#. If that only opens a menu, try *868#. Remaining minutes, data, and units are often in *555#. Vodafone lists 20 piasters for a balance check.',
    Carrier.etisalat =>
      'On a bundle, balance is *555#. Off a bundle it is often *888#. Consumption is *838# in the NTRA list. Data is sometimes *566#.',
    Carrier.we =>
      'Balance is *550#. Usage, including minutes, data, and mixes when the plan has them, is *414#.',
    Carrier.orange =>
      'Orange uses *100# for balance and usage. If the reply is only a menu, type the numbers by hand.',
  };
}
