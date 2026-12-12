class UssdSnapshot {
  const UssdSnapshot({
    this.balance,
    this.minutes,
    this.dataMb,
    this.mixes,
    this.validUntil,
  });

  final double? balance;
  final double? minutes;
  final double? dataMb;
  final double? mixes;
  final DateTime? validUntil;

  static const empty = UssdSnapshot();

  /// Keeps values already found and fills only the gaps.
  UssdSnapshot fillFrom(UssdSnapshot newer) {
    return UssdSnapshot(
      balance: balance ?? newer.balance,
      minutes: minutes ?? newer.minutes,
      dataMb: dataMb ?? newer.dataMb,
      mixes: mixes ?? newer.mixes,
      validUntil: validUntil ?? newer.validUntil,
    );
  }
}

const _number = r'\d+(?:[.,]\d+)*';

/// Converts Arabic-Indic and Persian digits, and the Arabic decimal mark, to
/// ASCII. Carrier USSD replies in Egypt are usually Arabic.
String normalizeUssdDigits(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + (rune - 0x06F0));
    } else if (rune == 0x066B) {
      buffer.write('.');
    } else if (rune == 0x066C) {
      // Arabic thousands separator.
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

double? parseLocalizedNumber(String raw) {
  var text = raw.trim();
  if (text.isEmpty) return null;
  final hasComma = text.contains(',');
  final hasDot = text.contains('.');
  if (hasComma && hasDot) {
    if (text.lastIndexOf(',') > text.lastIndexOf('.')) {
      text = text.replaceAll('.', '').replaceAll(',', '.');
    } else {
      text = text.replaceAll(',', '');
    }
  } else if (hasComma) {
    final parts = text.split(',');
    final thousands =
        parts.length > 1 &&
        parts.every((part) => part.isNotEmpty) &&
        parts.skip(1).every((part) => part.length == 3);
    text = thousands ? parts.join() : text.replaceAll(',', '.');
  }
  return double.tryParse(text);
}

class _Span {
  const _Span(this.start, this.end);
  final int start;
  final int end;
}

bool _overlaps(int start, int end, List<_Span> spans) {
  for (final span in spans) {
    if (start < span.end && end > span.start) return true;
  }
  return false;
}

List<_Span> _dateSpans(String text) {
  final dates = RegExp(r'\d{1,2}[/-]\d{1,2}[/-]\d{2,4}|\d{4}-\d{2}-\d{2}');
  return [for (final match in dates.allMatches(text)) _Span(match.start, match.end)];
}

class _Hit {
  const _Hit(this.value, this.at);
  final double value;
  final int at;
}

int _distanceToLabel(String text, int at) {
  final labels = RegExp(r'رصيد|balance', caseSensitive: false);
  var best = 1 << 20;
  var found = false;
  for (final match in labels.allMatches(text)) {
    found = true;
    final distance = (match.start - at).abs();
    if (distance < best) best = distance;
  }
  return found ? best : 1 << 20;
}

double? _balance(String text, List<_Span> dates) {
  final patterns = [
    RegExp(
      '(?:رصيد(?:ك|كم)?(?:\\s+الحالي)?(?:\\s+هو)?|current\\s+balance|balance)\\s*(?:is\\s*)?[:：]?\\s*($_number)',
      caseSensitive: false,
    ),
    RegExp(
      '($_number)\\s*(?:جنيه|جنية|ج\\.\\s*م|EGP|L\\.E\\.?)',
      caseSensitive: false,
    ),
    RegExp('(?:EGP|L\\.E\\.?)\\s*($_number)', caseSensitive: false),
    RegExp('($_number)\\s*ج(?=\\s|\$)'),
  ];
  final hits = <_Hit>[];
  for (final pattern in patterns) {
    for (final match in pattern.allMatches(text)) {
      if (_overlaps(match.start, match.end, dates)) continue;
      final raw = match.group(1);
      if (raw == null) continue;
      final value = parseLocalizedNumber(raw);
      if (value == null) continue;
      hits.add(_Hit(value, match.start));
    }
  }
  if (hits.isEmpty) return null;
  hits.sort((a, b) {
    final byLabel = _distanceToLabel(text, a.at).compareTo(_distanceToLabel(text, b.at));
    if (byLabel != 0) return byLabel;
    return a.at.compareTo(b.at);
  });
  return hits.first.value;
}

double? _minutes(String text, List<_Span> dates) {
  // Horizontal space only, so a number on the previous line is not glued
  // to a label on the next line.
  final pattern = RegExp(
    '(?:($_number)[ \\t]*(?:دقائق|دقيقة|(?:minutes|minute|mins|min)\\b))|(?:(?:دقائق|دقيقة|(?:minutes|minute|mins|min)\\b)[ \\t]*(?:المتبقية|المتبقي|remaining|left)?[ \\t]*[:：]?[ \\t]*($_number))',
    caseSensitive: false,
  );
  for (final match in pattern.allMatches(text)) {
    if (_overlaps(match.start, match.end, dates)) continue;
    final raw = match.group(1) ?? match.group(2);
    if (raw == null) continue;
    final value = parseLocalizedNumber(raw);
    if (value != null) return value;
  }
  return null;
}

double _toMegabytes(double value, String unit) {
  final normalized = unit.toLowerCase().replaceAll(RegExp(r'\s+'), '');
  if (normalized.startsWith('gb') || normalized.startsWith('جيجا')) {
    return value * 1024;
  }
  if (normalized.startsWith('tb') || normalized.startsWith('تيرا')) {
    return value * 1024 * 1024;
  }
  return value;
}

double? _dataMb(String text, List<_Span> dates) {
  final patterns = [
    RegExp(
      '($_number)\\s*(جيجابايت|جيجا\\s*بايت|جيجا|ميجابايتس|ميجابايت|ميجا\\s*بايت|ميجا)',
    ),
    RegExp('($_number)\\s*((?:tb|gb|mb)\\b)', caseSensitive: false),
  ];
  for (final pattern in patterns) {
    for (final match in pattern.allMatches(text)) {
      if (_overlaps(match.start, match.end, dates)) continue;
      final value = parseLocalizedNumber(match.group(1)!);
      final unit = match.group(2);
      if (value == null || unit == null) continue;
      return _toMegabytes(value, unit);
    }
  }
  return null;
}

bool _dataContext(String line) {
  return RegExp(
    r'ميجا|جيجا|نترنت|data|internet|\bmb\b|\bgb\b',
    caseSensitive: false,
  ).hasMatch(line);
}

double? _mixes(String text) {
  final pattern = RegExp(
    '(?:($_number)\\s*((?:مكسات|ميكسات|مكس|ميكس|وحدات|وحدة)|(?:(?:flexes|flex|mixes|mix|units|unit)\\b)))|(?:((?:مكسات|ميكسات|مكس|ميكس|وحدات|وحدة)|(?:(?:flexes|flex|mixes|mix|units|unit)\\b))\\s*[:：]?\\s*($_number))',
    caseSensitive: false,
  );
  for (final line in text.split(RegExp(r'\r?\n'))) {
    for (final match in pattern.allMatches(line)) {
      final keyword = (match.group(2) ?? match.group(3) ?? '').toLowerCase();
      final raw = match.group(1) ?? match.group(4);
      if (raw == null) continue;
      final generic =
          keyword == 'وحدات' ||
          keyword == 'وحدة' ||
          keyword == 'units' ||
          keyword == 'unit';
      if (generic && _dataContext(line)) continue;
      final value = parseLocalizedNumber(raw);
      if (value != null) return value;
    }
  }
  return null;
}

DateTime? _validUntil(String text) {
  final pattern = RegExp(
    r'(?:صالح\s+حتى|valid\s+until|expires(?:\s+on)?|expiry)\s*[:：]?\s*(\d{1,2}[/-]\d{1,2}[/-]\d{2,4}|\d{4}-\d{2}-\d{2})',
    caseSensitive: false,
  );
  final match = pattern.firstMatch(text);
  if (match == null) return null;
  return _parseCarrierDate(match.group(1)!);
}

DateTime? _parseCarrierDate(String value) {
  final iso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (iso != null) {
    return _validDate(
      int.parse(iso.group(1)!),
      int.parse(iso.group(2)!),
      int.parse(iso.group(3)!),
    );
  }
  final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{2,4})$').firstMatch(value);
  if (dmy == null) return null;
  var year = int.parse(dmy.group(3)!);
  if (year < 100) year += 2000;
  return _validDate(year, int.parse(dmy.group(2)!), int.parse(dmy.group(1)!));
}

DateTime? _validDate(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

UssdSnapshot parseUssdReply(String raw) {
  final text = normalizeUssdDigits(raw);
  if (text.trim().isEmpty) return UssdSnapshot.empty;
  final dates = _dateSpans(text);
  return UssdSnapshot(
    balance: _balance(text, dates),
    minutes: _minutes(text, dates),
    dataMb: _dataMb(text, dates),
    mixes: _mixes(text),
    validUntil: _validUntil(text),
  );
}
