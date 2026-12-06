import 'package:material_ui/material_ui.dart';

class AppColors {
  static const Color googleBlue = Color(0xFF1A73E8);
  static const Color surfaceGrey = Color(0xFFF8F9FA);
  static const Color borderGrey = Color(0xFFDADCE0);
  static const Color textPrimary = Color(0xFF202124);
  static const Color textSecondary = Color(0xFF5F6368);
  static const Color successGreen = Color(0xFF2E7D32);
}

/// Notificador global para que la App reaccione al cambio de tema
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);

class AppTheme {
  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.googleBlue,
      brightness: brightness,
      primary: isDark ? const Color(0xFF8AB4F8) : AppColors.googleBlue,
      surface: isDark ? const Color(0xFF202124) : Colors.white,
      surfaceContainerHighest: isDark
          ? const Color(0xFF3C4043)
          : const Color.fromARGB(255, 255, 255, 255),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF121212)
          : const Color.fromARGB(255, 255, 255, 255),

      // Bordes redondeados para todas las tarjetas
      cardTheme: CardThemeData(
        elevation: 0,
        color: isDark ? const Color(0xFF202124) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
              color: isDark
                  ? Colors.white10
                  : AppColors.borderGrey.withValues(alpha: 0.5)),
        ),
      ),

      // Bordes redondeados para todos los Diálogos y Modales
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? const Color(0xFF202124) : Colors.white,
      ),

      // Bordes redondeados para todos los Inputs (TextFields)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: isDark ? Colors.white24 : AppColors.borderGrey),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),

      // Bordes redondeados para Botones
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        ),
      ),

      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 2,
        scrolledUnderElevation: 0,
        backgroundColor: isDark ? const Color(0xFF202124) : Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static ThemeData get lightTheme => _buildTheme(Brightness.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark);
}

/// Función global para cambiar el tema
void switchTheme(ThemeMode mode) {
  themeNotifier.value = mode;
}
