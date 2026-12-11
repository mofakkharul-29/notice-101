import 'package:material_ui/material_ui.dart';

/// Brand starting points from the approved specification. Foreground uses
/// are adjusted (see [AppTokens]) so text meets WCAG AA contrast.
abstract final class BrandColors {
  static const cyan = Color(0xFF0891B2);
  static const paleCyan = Color(0xFFE6F6FA);
  static const ink = Color(0xFF0F2530);
  static const error = Color(0xFFE5484D);
}

/// Spacing scale used everywhere instead of ad-hoc numbers.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Minimum Android touch target.
  static const double minTouchTarget = 48;
}

abstract final class AppRadii {
  static const double card = 16;
  static const double tile = 12;
  static const double segment = 12;
  static const double pill = 999;
}

/// Motion that collapses to zero when the OS asks for reduced motion.
abstract final class AppMotion {
  static const standard = Duration(milliseconds: 220);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, [Duration base = standard]) =>
      reduced(context) ? Duration.zero : base;
}

/// Semantic colour tokens for light and dark themes.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.page,
    required this.card,
    required this.cardBorder,
    required this.cardUnread,
    required this.cardUnreadBorder,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.ink,
    required this.textSecondary,
    required this.iconTile,
    required this.iconTileUnread,
    required this.badge,
    required this.onBadge,
    required this.danger,
    required this.dangerText,
    required this.dangerSurface,
    required this.skeleton,
    required this.segmentTrack,
    required this.segmentSelected,
    required this.snackbar,
    required this.onSnackbar,
    required this.snackbarAction,
  });

  /// Off-white page, clean white cards, pale cyan unread treatment.
  static const light = AppTokens(
    page: Color(0xFFF5F8F9),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFDCE7EB),
    cardUnread: BrandColors.paleCyan,
    cardUnreadBorder: Color(0xFFA9DCE8),
    // #0891B2 is only 3.7:1 on white; cyan-700 reaches 5.4:1 for text/fills.
    accent: Color(0xFF0E7490),
    onAccent: Color(0xFFFFFFFF),
    accentText: Color(0xFF0E7490),
    ink: BrandColors.ink,
    textSecondary: Color(0xFF475F6A),
    iconTile: Color(0xFFEAF2F5),
    iconTileUnread: Color(0xFFFFFFFF),
    badge: Color(0xFF0E7490),
    onBadge: Color(0xFFFFFFFF),
    danger: BrandColors.error,
    // #E5484D is 3.9:1 on white; darker red reaches AA for body text.
    dangerText: Color(0xFFB4232A),
    dangerSurface: Color(0xFFFDECEC),
    skeleton: Color(0xFFE3ECEF),
    segmentTrack: Color(0xFFE7EFF2),
    segmentSelected: Color(0xFFFFFFFF),
    snackbar: BrandColors.ink,
    onSnackbar: Color(0xFFF1F7F9),
    snackbarAction: Color(0xFF67E8F9),
  );

  /// Deep ink page, lifted dark cards, readable cyan accents.
  static const dark = AppTokens(
    page: Color(0xFF0A1A21),
    card: Color(0xFF13262F),
    cardBorder: Color(0xFF213A45),
    cardUnread: Color(0xFF0F3340),
    cardUnreadBorder: Color(0xFF1E5566),
    accent: Color(0xFF22D3EE),
    onAccent: BrandColors.ink,
    accentText: Color(0xFF67E8F9),
    ink: Color(0xFFE6F1F4),
    textSecondary: Color(0xFFA7BDC6),
    iconTile: Color(0xFF1B3340),
    iconTileUnread: Color(0xFF134656),
    badge: Color(0xFF22D3EE),
    onBadge: BrandColors.ink,
    danger: Color(0xFFFF6B70),
    dangerText: Color(0xFFFF9EA1),
    dangerSurface: Color(0xFF3A1D22),
    skeleton: Color(0xFF1C3440),
    segmentTrack: Color(0xFF102129),
    segmentSelected: Color(0xFF1E3B48),
    snackbar: Color(0xFFE6F1F4),
    onSnackbar: BrandColors.ink,
    snackbarAction: Color(0xFF0E7490),
  );

  final Color page;
  final Color card;
  final Color cardBorder;
  final Color cardUnread;
  final Color cardUnreadBorder;
  final Color accent;
  final Color onAccent;
  final Color accentText;
  final Color ink;
  final Color textSecondary;
  final Color iconTile;
  final Color iconTileUnread;
  final Color badge;
  final Color onBadge;
  final Color danger;
  final Color dangerText;
  final Color dangerSurface;
  final Color skeleton;
  final Color segmentTrack;
  final Color segmentSelected;
  final Color snackbar;
  final Color onSnackbar;
  final Color snackbarAction;

  static AppTokens of(BuildContext context) =>
      Theme.of(context).extension<AppTokens>() ?? light;

  @override
  AppTokens copyWith({
    Color? page,
    Color? card,
    Color? cardBorder,
    Color? cardUnread,
    Color? cardUnreadBorder,
    Color? accent,
    Color? onAccent,
    Color? accentText,
    Color? ink,
    Color? textSecondary,
    Color? iconTile,
    Color? iconTileUnread,
    Color? badge,
    Color? onBadge,
    Color? danger,
    Color? dangerText,
    Color? dangerSurface,
    Color? skeleton,
    Color? segmentTrack,
    Color? segmentSelected,
    Color? snackbar,
    Color? onSnackbar,
    Color? snackbarAction,
  }) {
    return AppTokens(
      page: page ?? this.page,
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      cardUnread: cardUnread ?? this.cardUnread,
      cardUnreadBorder: cardUnreadBorder ?? this.cardUnreadBorder,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentText: accentText ?? this.accentText,
      ink: ink ?? this.ink,
      textSecondary: textSecondary ?? this.textSecondary,
      iconTile: iconTile ?? this.iconTile,
      iconTileUnread: iconTileUnread ?? this.iconTileUnread,
      badge: badge ?? this.badge,
      onBadge: onBadge ?? this.onBadge,
      danger: danger ?? this.danger,
      dangerText: dangerText ?? this.dangerText,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      skeleton: skeleton ?? this.skeleton,
      segmentTrack: segmentTrack ?? this.segmentTrack,
      segmentSelected: segmentSelected ?? this.segmentSelected,
      snackbar: snackbar ?? this.snackbar,
      onSnackbar: onSnackbar ?? this.onSnackbar,
      snackbarAction: snackbarAction ?? this.snackbarAction,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      page: l(page, other.page),
      card: l(card, other.card),
      cardBorder: l(cardBorder, other.cardBorder),
      cardUnread: l(cardUnread, other.cardUnread),
      cardUnreadBorder: l(cardUnreadBorder, other.cardUnreadBorder),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentText: l(accentText, other.accentText),
      ink: l(ink, other.ink),
      textSecondary: l(textSecondary, other.textSecondary),
      iconTile: l(iconTile, other.iconTile),
      iconTileUnread: l(iconTileUnread, other.iconTileUnread),
      badge: l(badge, other.badge),
      onBadge: l(onBadge, other.onBadge),
      danger: l(danger, other.danger),
      dangerText: l(dangerText, other.dangerText),
      dangerSurface: l(dangerSurface, other.dangerSurface),
      skeleton: l(skeleton, other.skeleton),
      segmentTrack: l(segmentTrack, other.segmentTrack),
      segmentSelected: l(segmentSelected, other.segmentSelected),
      snackbar: l(snackbar, other.snackbar),
      onSnackbar: l(onSnackbar, other.onSnackbar),
      snackbarAction: l(snackbarAction, other.snackbarAction),
    );
  }
}
