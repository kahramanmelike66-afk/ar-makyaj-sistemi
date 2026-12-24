import 'package:material_ui/material_ui.dart';

/// Uygulamanın **Old Money / Quiet Luxury** (Loro Piana · Chanel Beige · Celine
/// ilhamlı) yumuşak kaşmir krem, ılık keten, derin espresso ve mat bronz tasarım dili.
class AppTheme {
  const AppTheme._();

  // --- OLD MONEY AÇIK DIŞ TASARIM PALETİ (Göz yormayan sıcak kaşmir & espresso) ---
  static const Color creamBg = Color(0xFFF6F1E9);
  static const Color creamSurface = Color(0xFFFCF9F4);
  static const Color creamElevated = Color(0xFFEFE7DC);
  static const Color espressoInk = Color(0xFF2B211C);
  static const Color taupeMuted = Color(0xFF7B6C61);
  static const Color heritageEspresso = Color(0xFF3C2B23);
  static const Color antiqueBronze = Color(0xFFA68966);
  static const Color creamBorder = Color(0xFFDFD5C7);
  static const Color softBlushTint = Color(0xFFEDE0D6);

  // --- CANLI KAMERA & ALT PANEL PALETİ (Yumuşak kakao-kaşmir koyu cam) ---
  static const Color background = Color(0xFF171311);
  static const Color surface = Color(0xFF221C19);
  static const Color surfaceElevated = Color(0xFF2E2622);

  /// Sakin, olgun Old Money mürdüm-bordo vurgu (yüksek kontrastlı, göz yormaz)
  static const Color roseAccent = Color(0xFF8C434E);

  /// Mat saten şampanya-kum (parlamayan, sofistike metalik vurgu)
  static const Color roseGold = Color(0xFFD9C3A3);
  static const Color champagneLight = Color(0xFFF0E4D2);
  static const Color champagneDeep = Color(0xFFA68966);
  static const Color ivoryText = Color(0xFFFAF6EE);

  /// İnce mat şampanya kılcal kenarlık
  static const Color borderSubtle = Color(0x2CD9C3A3);

  /// Sakin mat şampanya-bronz geçişi
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [champagneLight, roseGold, champagneDeep],
  );

  /// Old Money sıcak kaşmir-keten arka plan geçişi
  static const LinearGradient oldMoneyBackdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFFAF6F0),
      creamBg,
      Color(0xFFEEE6DA),
    ],
    stops: [0.0, 0.55, 1.0],
  );

  /// Yumuşak kakao-espresso koyu arka plan geçişi
  static const LinearGradient obsidianBackdrop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFF241D1A),
      Color(0xFF1A1513),
      background,
    ],
    stops: [0.0, 0.4, 1.0],
  );

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: antiqueBronze,
      brightness: Brightness.dark,
      surface: surface,
      primary: roseAccent,
      secondary: roseGold,
      onPrimary: ivoryText,
      onSecondary: background,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: creamBg,
      dividerColor: creamBorder,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: espressoInk,
        iconTheme: IconThemeData(color: espressoInk),
        titleTextStyle: TextStyle(
          color: espressoInk,
          fontSize: 17.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.7,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: heritageEspresso,
          foregroundColor: ivoryText,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: espressoInk,
          backgroundColor: creamSurface,
          side: const BorderSide(color: creamBorder),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.3,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceElevated,
        selectedColor: roseAccent,
        side: BorderSide(color: roseGold.withValues(alpha: 0.24)),
        labelStyle: const TextStyle(color: ivoryText, fontSize: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: heritageEspresso,
        contentTextStyle: const TextStyle(color: ivoryText, fontSize: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: roseGold.withValues(alpha: 0.35)),
        ),
      ),
    );
  }
}
