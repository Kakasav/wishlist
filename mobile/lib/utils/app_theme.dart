import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tema "Emerald & Gold": hijau zamrud sebagai warna utama, emas sebagai aksen premium.
class AppTheme {
  AppTheme._();

  // ---------- Palet ----------
  static const seed = Color(0xFF0F766E);
  static const emerald = Color(0xFF0F766E);
  static const emeraldDeep = Color(0xFF06281F);
  static const emeraldMid = Color(0xFF0B4D3F);
  static const gold = Color(0xFFD4AF37);
  static const goldSoft = Color(0xFFF1D27A);
  static const success = Color(0xFF16A34A);
  static const danger = Color(0xFFDC2626);
  static const mlScan = Color(0xFF7C3AED);

  static const _latarTerang = Color(0xFFF6F8F5);
  static const _latarGelap = Color(0xFF0B1512);

  /// Gradasi header & kartu saldo.
  static const gradienHeader = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [emeraldDeep, emeraldMid, emerald],
  );

  /// Gradasi emas untuk progres & aksen.
  static const gradienEmas = LinearGradient(colors: [gold, goldSoft]);

  /// Bayangan lembut untuk kartu.
  static List<BoxShadow> bayangan(BuildContext context) {
    final gelap = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: (gelap ? Colors.black : emeraldDeep).withValues(alpha: gelap ? 0.35 : 0.08),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ];
  }

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final gelap = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      primary: gelap ? const Color(0xFF5EEAD4) : emerald,
      secondary: gold,
      tertiary: goldSoft,
      surface: gelap ? const Color(0xFF111D19) : Colors.white,
    );
    final latar = gelap ? _latarGelap : _latarTerang;
    final dasar = ThemeData(brightness: brightness, useMaterial3: true);
    final teks = GoogleFonts.plusJakartaSansTextTheme(dasar.textTheme).apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    final sudut14 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: latar,
      textTheme: teks.copyWith(
        headlineMedium: teks.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        headlineSmall: teks.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        titleLarge: teks.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: teks.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        labelLarge: teks.labelLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 0.2),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: latar,
        foregroundColor: scheme.onSurface,
        titleTextStyle: teks.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: gelap ? 0.25 : 0.45)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: gelap ? const Color(0xFF15241F) : Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        prefixIconColor: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.focused) ? scheme.primary : scheme.onSurfaceVariant,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.8),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: sudut14,
          backgroundColor: gelap ? const Color(0xFF14B8A6) : emerald,
          foregroundColor: Colors.white,
          textStyle: teks.labelLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: sudut14,
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.5)),
          textStyle: teks.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: teks.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: gelap ? goldSoft : emeraldDeep,
        foregroundColor: gelap ? emeraldDeep : goldSoft,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        elevation: 0,
        height: 70,
        indicatorColor: gold.withValues(alpha: gelap ? 0.25 : 0.22),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? (gelap ? goldSoft : emeraldDeep)
                : scheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => teks.labelMedium?.copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant.withValues(alpha: 0.4)),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
