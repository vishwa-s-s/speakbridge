import 'package:material_ui/material_ui.dart';

class SpeakBridgeTheme {
  SpeakBridgeTheme._();

  static const Color primaryTeal = Color(0xFF0F766E);
  static const Color primaryTealLight = Color(0xFF2DD4BF);
  static const Color accentAmber = Color(0xFFD97706);
  static const Color accentAmberDark = Color(0xFFFBBF24);
  static const Color softMint = Color(0xFFCCFBF1);
  static const Color deepNavy = Color(0xFF0B1220);
  static const Color successGreen = Color(0xFF059669);
  static const Color dangerRed = Color(0xFFDC2626);

  /// Generous line-height hierarchy tuned for both Tamil and English scripts
  /// so tall Tamil vowel signs and diacritics never clip on mobile or web.
  static TextTheme _buildTextTheme(TextTheme base, Color onSurface, Color onSurfaceVariant) {
    return base.copyWith(
      headlineSmall: base.headlineSmall?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w800,
        height: 1.3,
        letterSpacing: -0.2,
      ),
      titleLarge: base.titleLarge?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w800,
        height: 1.32,
        letterSpacing: -0.15,
      ),
      titleMedium: base.titleMedium?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      titleSmall: base.titleSmall?.copyWith(
        color: onSurface,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        color: onSurface,
        height: 1.48,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        color: onSurface,
        height: 1.46,
      ),
      bodySmall: base.bodySmall?.copyWith(
        color: onSurfaceVariant,
        height: 1.42,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.28,
      ),
    );
  }

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryTeal,
      brightness: Brightness.light,
      primary: primaryTeal,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFCCFBF1),
      onPrimaryContainer: const Color(0xFF115E59),
      secondary: accentAmber,
      onSecondary: Colors.white,
      secondaryContainer: const Color(0xFFFEF3C7),
      onSecondaryContainer: const Color(0xFF92400E),
      surface: Colors.white,
      onSurface: const Color(0xFF0F172A),
      onSurfaceVariant: const Color(0xFF475569),
      outline: const Color(0xFFCBD5E1),
      outlineVariant: const Color(0xFFE2E8F0),
      error: dangerRed,
    );

    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF3F6F9),
      textTheme: _buildTextTheme(base.textTheme, scheme.onSurface, scheme.onSurfaceVariant),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF3F6F9),
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: Color(0xFFD6DEE8)),
        selectedColor: const Color(0xFFCCFBF1),
        checkmarkColor: const Color(0xFF0F766E),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1E293B),
          height: 1.3,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, height: 1.25),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: const BorderSide(color: Color(0xFFCBD5E1)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, height: 1.25),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryTeal, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E8F0),
        thickness: 1,
        space: 20,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFFCBD5E1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: softMint,
        elevation: 2,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            height: 1.25,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? primaryTeal : const Color(0xFF475569),
          );
        }),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryTealLight,
      brightness: Brightness.dark,
      primary: primaryTealLight,
      onPrimary: const Color(0xFF042F2E),
      primaryContainer: const Color(0xFF134E4A),
      onPrimaryContainer: const Color(0xFF99F6E4),
      secondary: accentAmberDark,
      onSecondary: const Color(0xFF451A03),
      secondaryContainer: const Color(0xFF451A03),
      onSecondaryContainer: const Color(0xFFFDE68A),
      surface: const Color(0xFF131F35),
      onSurface: const Color(0xFFF1F5F9),
      onSurfaceVariant: const Color(0xFF94A3B8),
      outline: const Color(0xFF334155),
      outlineVariant: const Color(0xFF23324D),
      error: const Color(0xFFF87171),
    );

    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: deepNavy,
      textTheme: _buildTextTheme(base.textTheme, scheme.onSurface, scheme.onSurfaceVariant),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF131F35),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF23324D), width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: deepNavy,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0.5,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: const BorderSide(color: Color(0xFF2B3D5B)),
        selectedColor: const Color(0xFF134E4A),
        checkmarkColor: primaryTealLight,
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Color(0xFFE2E8F0),
          height: 1.3,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, height: 1.25),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: const BorderSide(color: Color(0xFF334155)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, height: 1.25),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF19263E),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFF2B3D5B)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryTealLight, width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFF23324D),
        thickness: 1,
        space: 20,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xFF131F35),
        surfaceTintColor: Colors.transparent,
        dragHandleColor: Color(0xFF334155),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0F192B),
        surfaceTintColor: Colors.transparent,
        indicatorColor: const Color(0xFF134E4A),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            height: 1.25,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? primaryTealLight : const Color(0xFF94A3B8),
          );
        }),
      ),
    );
  }

  static IconData modeIcon(String iconName) {
    switch (iconName) {
      case 'chat_bubble_outline':
        return Icons.chat_bubble_outline;
      case 'school_outlined':
        return Icons.school_outlined;
      case 'work_outline':
        return Icons.work_outline;
      case 'business_center_outlined':
        return Icons.business_center_outlined;
      case 'directions_bus_outlined':
        return Icons.directions_bus_outlined;
      case 'record_voice_over_outlined':
        return Icons.record_voice_over_outlined;
      case 'call_outlined':
        return Icons.call_outlined;
      default:
        return Icons.forum_outlined;
    }
  }
}
