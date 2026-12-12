import 'package:duekeep/logic/ussd_codes.dart';
import 'package:duekeep/logic/ussd_parser.dart';
import 'package:duekeep/models/records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('numbers accept arabic digits, decimals, and thousands', () {
    expect(normalizeUssdDigits('٢٥٫٥٠'), '25.50');
    expect(parseLocalizedNumber('25.50'), 25.5);
    expect(parseLocalizedNumber('25,50'), 25.5);
    expect(parseLocalizedNumber('1,500'), 1500);
    expect(parseLocalizedNumber('1,500.25'), 1500.25);
  });

  test('vodafone balance reply', () {
    final snapshot = parseUssdReply('''
رصيدك الحالي 25.50 جنيه
صالح حتى 15/01/2027
''');
    expect(snapshot.balance, 25.5);
    expect(snapshot.minutes, isNull);
    expect(snapshot.validUntil, DateTime(2027, 1, 15));
  });

  test('arabic-indic balance', () {
    expect(parseUssdReply('رصيدك ٢٥٫٥٠ جنيه').balance, 25.5);
    expect(parseUssdReply('رصيدك هو 10.25 جنيه').balance, 10.25);
    expect(parseUssdReply('رصيدك 3.15 ج').balance, 3.15);
  });

  test('bundle reply fills minutes, data, and mixes', () {
    final snapshot = parseUssdReply('''
المتبقي من الدقائق: 120 دقيقة
الرسائل: 40
الإنترنت: 3.5 جيجا
الوحدات: 80
''');
    expect(snapshot.minutes, 120);
    expect(snapshot.dataMb, closeTo(3.5 * 1024, 0.001));
    expect(snapshot.mixes, 80);
    expect(snapshot.balance, isNull);
  });

  test('english orange-style reply', () {
    final snapshot = parseUssdReply('''
Balance: 12.75 EGP
Minutes: 200
Data: 1.2 GB
Units: 30
Valid until 22/03/2027
''');
    expect(snapshot.balance, 12.75);
    expect(snapshot.minutes, 200);
    expect(snapshot.dataMb, closeTo(1.2 * 1024, 0.001));
    expect(snapshot.mixes, 30);
    expect(snapshot.validUntil, DateTime(2027, 3, 22));
  });

  test('we usage reply', () {
    final snapshot = parseUssdReply('''
الدقائق: 45
الميجابايتس: 1500 MB
المكسات: 20
''');
    expect(snapshot.minutes, 45);
    expect(snapshot.dataMb, 1500);
    expect(snapshot.mixes, 20);
  });

  test('a recharge date is not the balance', () {
    final snapshot = parseUssdReply('''
آخر شحن 10/12/2026
رصيدك 8 جنيه
''');
    expect(snapshot.balance, 8);
  });

  test('the balance nearest the balance label wins', () {
    final snapshot = parseUssdReply('''
لشحن 5 جنيه اضغط 1
رصيدك الحالي 42.5 جنيه
''');
    expect(snapshot.balance, 42.5);
  });

  test('data units and mixes stay apart', () {
    final snapshot = parseUssdReply('''
وحدات الانترنت: 2 جيجا
المكسات: 5
Remaining data 512 MB
''');
    expect(snapshot.dataMb, closeTo(2 * 1024, 0.001));
    expect(snapshot.mixes, 5);
  });

  test('balance without a currency word, and comma amounts', () {
    final plain = parseUssdReply('Your current balance is 7.25\nMinutes left: 15');
    expect(plain.balance, 7.25);
    expect(plain.minutes, 15);
    final commas = parseUssdReply('Data: 1,500 MB\nBalance: 25,50 EGP');
    expect(commas.dataMb, 1500);
    expect(commas.balance, 25.5);
  });

  test('empty and gap-filling merge', () {
    expect(parseUssdReply('   ').balance, isNull);
    expect(parseUssdReply('   ').minutes, isNull);
    expect(parseUssdReply('').balance, isNull);
    final merged = parseUssdReply('رصيدك 8 جنيه').fillFrom(
      parseUssdReply('الدقائق: 10\nالمكسات: 2'),
    );
    expect(merged.balance, 8);
    expect(merged.minutes, 10);
    expect(merged.mixes, 2);
    final kept = merged.fillFrom(parseUssdReply('رصيدك 99 جنيه'));
    expect(kept.balance, 8);
  });

  test('label without a unit still finds minutes', () {
    expect(parseUssdReply('الدقائق المتبقية 1000').minutes, 1000);
  });

  test('default codes are deduped with balance first', () {
    expect(codesToRun(defaultCodesFor(Carrier.vodafone)), ['*868*1#', '*555#']);
    expect(codesToRun(defaultCodesFor(Carrier.orange)), ['*100#']);
    expect(codesToRun(defaultCodesFor(Carrier.etisalat)), ['*555#', '*838#', '*566#']);
    expect(
      codesToRun(const UssdCodeSet(balance: ' *550# ', minutes: '', data: '*550#', mixes: '')),
      ['*550#'],
    );
  });
}
