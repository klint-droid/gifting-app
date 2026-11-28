import 'package:flutter/material.dart';

class FestiveTheme {
  static const Color midnightBg = Color(0xFF0A192F);
  static const Color cardSurface = Color(0xFF112240);
  static const Color cardElevated = Color(0xFF1A3358);
  static const Color cranberry = Color(0xFFE11D48);
  static const Color pineGreen = Color(0xFF10B981);
  static const Color starlightGold = Color(0xFFFBBF24);
  static const Color snowWhite = Color(0xFFF8FAFC);
  static const Color frostMuted = Color(0xFFCBD5E1);

  static ThemeData build() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: cranberry,
      brightness: Brightness.dark,
      primary: cranberry,
      onPrimary: Colors.white,
      secondary: starlightGold,
      onSecondary: const Color(0xFF1F1300),
      tertiary: pineGreen,
      surface: cardSurface,
      onSurface: snowWhite,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: midnightBg,
      colorScheme: colorScheme,
      cardTheme: CardThemeData(
        color: cardElevated,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          foregroundColor: snowWhite,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: midnightBg.withValues(alpha: 0.78),
        labelStyle: const TextStyle(color: frostMuted, fontSize: 14.5),
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14.5),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: starlightGold, width: 1.8),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardElevated,
        selectedColor: cranberry.withValues(alpha: 0.32),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.20)),
        labelStyle: const TextStyle(color: snowWhite, fontSize: 13.5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.16)),
        ),
      ),
    );
  }
}

/// Presents a centered rounded dialog on desktop/tablet (`width >= 640`)
/// and a scrollable bottom sheet on mobile (`width < 640`), avoiding the
/// awkward bottom-clipped narrow sheet effect on wide web viewports.
Future<T?> showFestiveModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxWidth = 560,
  double maxHeightFactor = 0.88,
}) {
  final screenSize = MediaQuery.sizeOf(context);
  if (screenSize.width >= 640) {
    return showDialog<T>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.62),
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: screenSize.height * maxHeightFactor,
          ),
          child: builder(ctx),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: screenSize.height * 0.92,
      ),
      child: builder(ctx),
    ),
  );
}
