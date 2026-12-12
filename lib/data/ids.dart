import 'dart:math';

String newId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(16);
  final salt = Random().nextInt(0x7fffffff).toRadixString(16);
  return '$time-$salt';
}
