import 'package:material_ui/material_ui.dart';

import 'app_tokens.dart';

abstract final class AppTheme {
  /// Bundled offline Bangla font (official Noto Sans Bengali, SIL OFL 1.1).
  /// Used as fallback so Latin keeps the platform font and every Bangla
  /// glyph renders with the bundled face.
  static const bengaliFontFamily = 'NotoSansBengali';

  static ThemeData light() => _build(AppTokens.light, Brightness.light);

  static ThemeData dark() => _build(AppTokens.dark, Brightness.dark);

  static ThemeData _build(AppTokens t, Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: BrandColors.cyan,
          brightness: brightness,
        ).copyWith(
          primary: t.accent,
          onPrimary: t.onAccent,
          primaryContainer: t.cardUnread,
          onPrimaryContainer: t.ink,
          surface: t.card,
          onSurface: t.ink,
          onSurfaceVariant: t.textSecondary,
          surfaceContainerLow: t.card,
          surfaceContainer: t.card,
          surfaceContainerHigh: t.card,
          outline: t.cardBorder,
          outlineVariant: t.cardBorder,
          error: t.danger,
          onError: brightness == Brightness.light
              ? const Color(0xFFFFFFFF)
              : BrandColors.ink,
          inverseSurface: t.snackbar,
          onInverseSurface: t.onSnackbar,
        );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.page,
      fontFamilyFallback: const [bengaliFontFamily],
      extensions: [t],
    );

    final text = base.textTheme.apply(bodyColor: t.ink, displayColor: t.ink);

    return base.copyWith(
      textTheme: text.copyWith(
        headlineSmall: text.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: text.titleMedium?.copyWith(height: 1.35),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.55),
      ),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: t.snackbar,
        contentTextStyle: text.bodyMedium?.copyWith(color: t.onSnackbar),
        actionTextColor: t.snackbarAction,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.tile),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: t.textSecondary,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, AppSpacing.minTouchTarget),
          backgroundColor: t.accent,
          foregroundColor: t.onAccent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.tile),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(64, AppSpacing.minTouchTarget),
          foregroundColor: t.accentText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, AppSpacing.minTouchTarget),
          foregroundColor: t.accentText,
          side: BorderSide(color: t.cardUnreadBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.tile),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size.square(AppSpacing.minTouchTarget),
          foregroundColor: t.ink,
        ),
      ),
      listTileTheme: ListTileThemeData(
        minVerticalPadding: AppSpacing.md,
        iconColor: t.accentText,
        textColor: t.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.tile),
        ),
      ),
      dividerTheme: DividerThemeData(color: t.cardBorder, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: t.accent),
    );
  }
}
