import 'package:material_ui/material_ui.dart';

/// Pastel yellow + crisp white (light) / warm charcoal (dark) productivity theme.
abstract final class AppTheme {
  static const Color pastelYellow = Color(0xFFFBE274);
  static const Color pastelYellowSoft = Color(0xFFFEF3C7);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color offWhite = Color(0xFFFAFAFA);
  static const Color warmSurfaceAlt = Color(0xFFF5F3EE);
  static const Color charcoal = Color(0xFF1F1E1B);
  static const Color warmGray = Color(0xFF71717A);
  static const Color amberAccent = Color(0xFFD97706);
  static const Color terracotta = Color(0xFFC2410C);
  static const Color sageGreen = Color(0xFF2E7D5B);
  static const Color softBorder = Color(0xFFEBEAE6);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: charcoal.withValues(alpha: 0.05),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ];

  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: amberAccent,
      onPrimary: Colors.white,
      primaryContainer: pastelYellowSoft,
      onPrimaryContainer: charcoal,
      secondary: charcoal,
      onSecondary: Colors.white,
      secondaryContainer: warmSurfaceAlt,
      onSecondaryContainer: charcoal,
      surface: offWhite,
      onSurface: charcoal,
      surfaceContainerLowest: pureWhite,
      surfaceContainerHighest: warmSurfaceAlt,
      onSurfaceVariant: warmGray,
      outline: softBorder,
      error: terracotta,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: offWhite,
      appBarTheme: const AppBarTheme(
        backgroundColor: pastelYellow,
        foregroundColor: charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: charcoal,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
      ),
      cardTheme: CardThemeData(
        color: pureWhite,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: softBorder),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: pureWhite,
        indicatorColor: pastelYellowSoft,
        iconTheme: WidgetStateProperty.all(
          const IconThemeData(size: 26),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: charcoal,
            );
          }
          return const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: warmGray,
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: charcoal,
        foregroundColor: pureWhite,
        elevation: 3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: softBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: softBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: amberAccent, width: 1.5),
        ),
      ),
    );
  }

  static ThemeData get dark {
    const darkBg = Color(0xFF171614);
    const darkCard = Color(0xFF211F1C);
    const darkSurfaceAlt = Color(0xFF2B2824);
    const darkBorder = Color(0xFF38342E);
    const darkText = Color(0xFFF5F3EF);
    const darkMuted = Color(0xFFB5AFA6);
    const darkAmber = Color(0xFFF59E0B);

    const colorScheme = ColorScheme.dark(
      primary: darkAmber,
      onPrimary: charcoal,
      primaryContainer: Color(0xFF451A03),
      onPrimaryContainer: Color(0xFFFDE68A),
      secondary: Color(0xFFE7E5E4),
      onSecondary: charcoal,
      surface: darkBg,
      onSurface: darkText,
      surfaceContainerLowest: darkCard,
      surfaceContainerHighest: darkSurfaceAlt,
      onSurfaceVariant: darkMuted,
      outline: darkBorder,
      error: Color(0xFFF87171),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: pastelYellow,
        foregroundColor: charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: darkCard,
        indicatorColor: const Color(0xFF451A03),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(size: 26, color: darkAmber);
          }
          return const IconThemeData(size: 26, color: darkMuted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: darkText,
            );
          }
          return const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: darkMuted,
          );
        }),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: darkAmber,
        foregroundColor: charcoal,
        elevation: 3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: darkAmber, width: 1.5),
        ),
      ),
    );
  }
}
