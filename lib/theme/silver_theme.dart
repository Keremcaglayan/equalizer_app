import 'package:flutter/material.dart';

/// Saf Monokrom Hi-Fi tema: obsidyen siyahı, katmanlı grafit geçişler ve
/// fırçalanmış gümüş/platin kenarlık detayları.
class SilverTheme {
  SilverTheme._();

  // ---- Zemin ve yüzey tonları (düz siyah yerine yumuşak geçişli tonlar) ----
  static const Color bgTop = Color(0xFF14171E);
  static const Color bgMid = Color(0xFF0A0C10);
  static const Color bgBottom = Color(0xFF040507);

  static const Color surfaceHigh = Color(0xFF20252F);
  static const Color surfaceMid = Color(0xFF151820);
  static const Color surfaceLow = Color(0xFF0E1016);
  static const Color surfaceDialog = Color(0xFF13161D);

  static const Color railTrough = Color(0xFF090B0F);
  static const Color chipFill = Color(0xFF1A1E26);

  // ---- Gümüş / platin metalik tonlar ----
  static const Color platinum = Color(0xFFF2F5F9);
  static const Color silverBright = Color(0xFFD6DDE7);
  static const Color silver = Color(0xFFAAB4C3);
  static const Color steel = Color(0xFF7B8596);
  static const Color graphite = Color(0xFF474F5E);
  static const Color carbonBorder = Color(0xFF2B313C);

  // ---- Yalnızca silme/hata için kontrollü, yumuşak kırmızı ----
  static const Color danger = Color(0xFFE57B84);
  static const Color dangerSurface = Color(0xFF2A161A);

  /// Sürüklerken sağa-sola titremeyen sabit genişlikli (tabular) rakam stili.
  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle tabular(TextStyle? base) =>
      (base ?? const TextStyle()).copyWith(fontFeatures: tabularFeatures);

  static const LinearGradient pageGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.42, 1.0],
    colors: [bgTop, bgMid, bgBottom],
  );

  static const LinearGradient cardGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.5, 1.0],
    colors: [Color(0xFF1D212A), surfaceMid, surfaceLow],
  );

  static const LinearGradient cardActiveGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.55, 1.0],
    colors: [Color(0xFF262B36), Color(0xFF191D26), Color(0xFF11141B)],
  );

  static const LinearGradient primaryButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.48, 1.0],
    colors: [Color(0xFFF4F7FB), Color(0xFFC9D1DD), Color(0xFF9EA8B8)],
  );

  static const LinearGradient tonalButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2E3442), Color(0xFF1D222C), Color(0xFF151921)],
  );

  static const LinearGradient outlinedButtonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B1F28), Color(0xFF11141A)],
  );

  static const LinearGradient navBarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF151921), Color(0xFF0A0C10)],
  );

  static const LinearGradient silverBorderSubtle = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x4ADCE2EB),
      Color(0x208C96A6),
      Color(0x383A4250),
    ],
  );

  static const LinearGradient silverBorderStandard = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.45, 1.0],
    colors: [
      Color(0x88EBF0F7),
      Color(0x368E98A8),
      Color(0x55525B6B),
    ],
  );

  static const LinearGradient silverBorderBright = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0.0, 0.4, 1.0],
    colors: [
      Color(0xDEFFFFFF),
      Color(0x6CC3CCD9),
      Color(0x786F7A8C),
    ],
  );

  static const LinearGradient dangerBorder = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xA6F29CA4),
      Color(0x45B04D57),
      Color(0x666E2E35),
    ],
  );

  static const LinearGradient topSpecularGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    stops: [0.0, 0.22, 0.5, 0.78, 1.0],
    colors: [
      Color(0x00FFFFFF),
      Color(0x36E6ECF5),
      Color(0x66FFFFFF),
      Color(0x36E6ECF5),
      Color(0x00FFFFFF),
    ],
  );

  static const LinearGradient hairlineDividerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0x00C8D0DC),
      Color(0x4AD8E0EB),
      Color(0x00C8D0DC),
    ],
  );

  static ThemeData buildDarkTheme() {
    const scheme = ColorScheme.dark(
      primary: platinum,
      onPrimary: Color(0xFF0A0C10),
      primaryContainer: Color(0xFF282E3A),
      onPrimaryContainer: platinum,
      secondary: silver,
      onSecondary: Color(0xFF0B0D11),
      secondaryContainer: Color(0xFF1F242E),
      onSecondaryContainer: silverBright,
      tertiary: silverBright,
      onTertiary: Color(0xFF0B0D11),
      surface: surfaceMid,
      onSurface: Color(0xFFECEFF4),
      surfaceContainerHighest: surfaceHigh,
      onSurfaceVariant: Color(0xFF9AA4B4),
      outline: graphite,
      outlineVariant: carbonBorder,
      error: danger,
      onError: Color(0xFF1E0B0E),
      errorContainer: dangerSurface,
      onErrorContainer: Color(0xFFFFC9CE),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: bgMid,
      splashColor: platinum.withValues(alpha: 0.14),
      highlightColor: silverBright.withValues(alpha: 0.08),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: platinum,
        titleTextStyle: TextStyle(
          color: platinum,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x2BC8D0DC),
        thickness: 0.8,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return graphite;
          if (states.contains(WidgetState.selected)) return platinum;
          return const Color(0xFF8892A2);
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xFF4C5566);
          }
          return const Color(0xFF14171F);
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const Color(0xCCE6ECF5);
          }
          return const Color(0x667C8698);
        }),
        trackOutlineWidth: const WidgetStatePropertyAll(1.1),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceDialog,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0x66D6DDE7), width: 1),
        ),
        titleTextStyle: const TextStyle(
          color: platinum,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1F242E),
        contentTextStyle: const TextStyle(color: platinum),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0x66D6DDE7), width: 0.9),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0E1117),
        labelStyle: const TextStyle(color: silver),
        hintStyle: const TextStyle(color: steel),
        helperStyle: const TextStyle(color: steel),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x55B8C2D1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0x55B8C2D1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: platinum, width: 1.4),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: silverBright,
          overlayColor: platinum.withValues(alpha: 0.14),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: silverBright,
          overlayColor: platinum.withValues(alpha: 0.14),
        ),
      ),
      dropdownMenuTheme: const DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(surfaceDialog),
        ),
      ),
    );
  }
}
