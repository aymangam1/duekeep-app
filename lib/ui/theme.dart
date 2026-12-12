import 'package:material_ui/material_ui.dart';

import '../models/records.dart';

const ink = Color(0xFF1C1915);
const paper = Color(0xFFF3EEE4);
const card = Color(0xFFFFFCF7);
const rule = Color(0xFFE4D9C8);
const green = Color(0xFF0F6E56);
const greenSoft = Color(0xFFE3EFE8);
const amber = Color(0xFF8A4B08);
const amberSoft = Color(0xFFF8E6C8);
const overdue = Color(0xFF8C1D2C);
const overdueSoft = Color(0xFFF3D6D8);

ThemeData duekeepTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: green,
    brightness: Brightness.light,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme.copyWith(
      primary: green,
      onPrimary: Colors.white,
      surface: card,
      onSurface: ink,
    ),
    scaffoldBackgroundColor: paper,
    fontFamily: 'SourceSans3',
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: green,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: rule),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: card,
      indicatorColor: greenSoft,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

TextStyle displayStyle() {
  return const TextStyle(
    fontFamily: 'Fraunces',
    fontSize: 34,
    fontWeight: FontWeight.w600,
    color: ink,
    height: 1.05,
  );
}

Color carrierColor(Carrier carrier) {
  return switch (carrier) {
    Carrier.vodafone => const Color(0xFFE60000),
    Carrier.etisalat => const Color(0xFF0B8A4B),
    Carrier.we => const Color(0xFF6A1B9A),
    Carrier.orange => const Color(0xFFF05A00),
  };
}

({Color fg, Color bg}) daysColors(int days) {
  if (days < 0 || days <= 2) return (fg: overdue, bg: overdueSoft);
  if (days <= 7) return (fg: amber, bg: amberSoft);
  return (fg: green, bg: greenSoft);
}
