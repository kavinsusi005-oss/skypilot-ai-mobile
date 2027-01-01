import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Futuristic dark cyan/blue HUD palette matching SKYPILOT AI Desktop.
class SkyColors {
  static const Color bg = Color(0xFF00060A);
  static const Color surface = Color(0xFF010D14);
  static const Color card = Color(0xFF01141F);
  static const Color cardElevated = Color(0xFF021F2F);
  static const Color border = Color(0xFF0D3347);
  static const Color borderBright = Color(0xFF1A5C7A);

  static const Color cyan = Color(0xFF00D4FF);
  static const Color cyanDim = Color(0xFF007A99);
  static const Color green = Color(0xFF00FF88);
  static const Color amber = Color(0xFFFFCC00);
  static const Color orange = Color(0xFFFF6B00);
  static const Color red = Color(0xFFFF3355);

  static const Color textPrimary = Color(0xFFE6FCFF);
  static const Color textSecondary = Color(0xFF8FFBFF);
  static const Color textMuted = Color(0xFF5AB8CC);
  static const Color textDim = Color(0xFF3A7B8A);
}

class SkyPilotTheme {
  static ThemeData dark() {
    final baseText = GoogleFonts.interTextTheme(ThemeData.dark().textTheme);
    final monoText = GoogleFonts.jetBrainsMonoTextTheme(baseText);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SkyColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: SkyColors.cyan,
        onPrimary: Colors.black,
        secondary: SkyColors.green,
        onSecondary: Colors.black,
        surface: SkyColors.surface,
        onSurface: SkyColors.textPrimary,
        error: SkyColors.red,
        onError: Colors.white,
      ),
      textTheme: baseText.copyWith(
        headlineMedium: monoText.headlineMedium?.copyWith(
          color: SkyColors.cyan,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
        ),
        titleLarge: monoText.titleLarge?.copyWith(
          color: SkyColors.textPrimary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          color: SkyColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          color: SkyColors.textPrimary,
          height: 1.4,
        ),
        labelSmall: monoText.labelSmall?.copyWith(
          color: SkyColors.textMuted,
          letterSpacing: 0.8,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: SkyColors.surface,
        foregroundColor: SkyColors.cyan,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.jetBrainsMono(
          color: SkyColors.cyan,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
        ),
      ),
      cardTheme: CardThemeData(
        color: SkyColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: SkyColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF000C13),
        hintStyle: const TextStyle(color: SkyColors.textDim),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SkyColors.borderBright),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SkyColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: SkyColors.cyan, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF008EB3),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: SkyColors.cyan, width: 1),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: SkyColors.textSecondary,
          side: const BorderSide(color: SkyColors.borderBright),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: SkyColors.surface,
        indicatorColor: const Color(0xFF032D45),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? SkyColors.cyan : SkyColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? SkyColors.cyan : SkyColors.textMuted,
          );
        }),
      ),
      dividerColor: SkyColors.border,
    );
  }
}
