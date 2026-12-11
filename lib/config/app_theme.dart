import 'package:flutter/material.dart';

class AppTheme {
  static const Color bgCharcoal = Color(0xFF0B0A0D);
  static const Color bgWarmGlow = Color(0xFF1A150D);
  static const Color cardDark = Color(0xFF17161B);
  static const Color surfaceElevated = Color(0xFF1F1D24);
  static const Color borderSubtle = Color(0xFF2B2833);

  static const Color goldPrimary = Color(0xFFDFBD52);
  static const Color goldLight = Color(0xFFF1D476);
  static const Color goldDark = Color(0xFF9F7E28);

  static const Color ivoryText = Color(0xFFF6F3EB);
  static const Color mutedText = Color(0xFF9E98A6);

  static const Color emeraldOk = Color(0xFF22C55E);
  static const Color emeraldBg = Color(0xFF0E2B1E);
  static const Color amberWarn = Color(0xFFF5A623);
  static const Color crimsonErr = Color(0xFFE05260);
  static const Color skyInfo = Color(0xFF4CA6FF);

  static ThemeData get darkLuxuryTheme {
    const colorScheme = ColorScheme.dark(
      primary: goldPrimary,
      onPrimary: bgCharcoal,
      secondary: goldLight,
      onSecondary: bgCharcoal,
      surface: cardDark,
      onSurface: ivoryText,
      error: crimsonErr,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bgCharcoal,
      appBarTheme: const AppBarTheme(
        backgroundColor: bgCharcoal,
        foregroundColor: ivoryText,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ivoryText,
          fontSize: 17,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: goldPrimary.withValues(alpha: 0.4)),
        ),
        titleTextStyle: const TextStyle(
          color: ivoryText,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardDark,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: goldPrimary,
          foregroundColor: bgCharcoal,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14.5,
            letterSpacing: 0.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: goldLight,
          side: const BorderSide(color: borderSubtle, width: 1.2),
          backgroundColor: surfaceElevated,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        labelStyle: const TextStyle(color: mutedText),
        hintStyle: TextStyle(color: mutedText.withValues(alpha: 0.7)),
        prefixIconColor: goldPrimary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: goldPrimary, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF121116),
        indicatorColor: goldPrimary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: goldLight,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            );
          }
          return const TextStyle(color: mutedText, fontSize: 11.5);
        }),
      ),
      dividerTheme: const DividerThemeData(color: borderSubtle),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: const TextStyle(color: ivoryText),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static Color estadoColor(String estado) {
    switch (estado.toUpperCase()) {
      case 'CONFIRMADA':
        return emeraldOk;
      case 'EN_PROCESO':
        return skyInfo;
      case 'COMPLETADA':
        return emeraldOk;
      case 'CANCELADA':
        return crimsonErr;
      case 'PENDIENTE_WHATSAPP':
      case 'PENDIENTE':
      default:
        return amberWarn;
    }
  }

  static String estadoLabel(String estado) {
    switch (estado.toUpperCase()) {
      case 'PENDIENTE_WHATSAPP':
        return 'Pendiente WhatsApp';
      case 'PENDIENTE':
        return 'Pendiente';
      case 'CONFIRMADA':
        return 'Confirmada';
      case 'EN_PROCESO':
        return 'En Curso';
      case 'COMPLETADA':
        return 'Completada';
      case 'CANCELADA':
        return 'Cancelada';
      default:
        return estado;
    }
  }
}
