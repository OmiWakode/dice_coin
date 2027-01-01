import 'package:material_ui/material_ui.dart';

/// User-selectable color theme mode for the app.
enum AppThemePreference {
  system,
  light,
  dark;

  ThemeMode get themeMode => switch (this) {
        AppThemePreference.system => ThemeMode.system,
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
      };

  String get shortLabel => switch (this) {
        AppThemePreference.system => 'Auto',
        AppThemePreference.light => 'Light',
        AppThemePreference.dark => 'Dark',
      };

  String get semanticsLabel => switch (this) {
        AppThemePreference.system => 'Theme: Auto (follows system)',
        AppThemePreference.light => 'Theme: Light mode',
        AppThemePreference.dark => 'Theme: Dark mode',
      };

  IconData get icon => switch (this) {
        AppThemePreference.system => Icons.brightness_auto_rounded,
        AppThemePreference.light => Icons.light_mode_rounded,
        AppThemePreference.dark => Icons.dark_mode_rounded,
      };

  AppThemePreference get next => switch (this) {
        AppThemePreference.system => AppThemePreference.light,
        AppThemePreference.light => AppThemePreference.dark,
        AppThemePreference.dark => AppThemePreference.system,
      };

  static AppThemePreference fromStorage(String? value) {
    return switch (value) {
      'light' => AppThemePreference.light,
      'dark' => AppThemePreference.dark,
      _ => AppThemePreference.system,
    };
  }
}

/// Studio Tabletop design tokens for Light and Dark modes.
@immutable
class StudioThemeColors extends ThemeExtension<StudioThemeColors> {
  final Color scaffoldBg;
  final Color hudBg;
  final Color diceStageCenter;
  final Color diceStageEdge;
  final Color coinStageCenter;
  final Color coinStageEdge;
  final Color diceWatermark;
  final Color coinWatermark;
  final Color diceBadgeBg;
  final Color diceBadgeText;
  final Color coinBadgeBg;
  final Color coinBadgeText;
  final Color pillBg;
  final Color pillActiveBg;
  final Color pillBorder;
  final Color divider;
  final Color adBg;
  final Color textPrimary;
  final Color textMuted;

  const StudioThemeColors({
    required this.scaffoldBg,
    required this.hudBg,
    required this.diceStageCenter,
    required this.diceStageEdge,
    required this.coinStageCenter,
    required this.coinStageEdge,
    required this.diceWatermark,
    required this.coinWatermark,
    required this.diceBadgeBg,
    required this.diceBadgeText,
    required this.coinBadgeBg,
    required this.coinBadgeText,
    required this.pillBg,
    required this.pillActiveBg,
    required this.pillBorder,
    required this.divider,
    required this.adBg,
    required this.textPrimary,
    required this.textMuted,
  });

  static const StudioThemeColors light = StudioThemeColors(
    scaffoldBg: Color(0xFFF3F4F8),
    hudBg: Color(0xFFF3F4F8),
    diceStageCenter: Color(0xFFFFF8F8),
    diceStageEdge: Color(0xFFF3EBEB),
    coinStageCenter: Color(0xFFF7FAFF),
    coinStageEdge: Color(0xFFEAEFF8),
    diceWatermark: Color.fromRGBO(165, 22, 34, 0.08),
    coinWatermark: Color.fromRGBO(16, 62, 168, 0.08),
    diceBadgeBg: Color.fromRGBO(220, 38, 38, 0.11),
    diceBadgeText: Color(0xFFB91C1C),
    coinBadgeBg: Color.fromRGBO(37, 99, 235, 0.11),
    coinBadgeText: Color(0xFF1D4ED8),
    pillBg: Color.fromRGBO(255, 255, 255, 0.90),
    pillActiveBg: Color.fromRGBO(17, 22, 36, 0.08),
    pillBorder: Color.fromRGBO(17, 22, 36, 0.12),
    divider: Color.fromRGBO(17, 22, 36, 0.10),
    adBg: Color(0xFFE8EBF2),
    textPrimary: Color(0xFF111624),
    textMuted: Color.fromRGBO(17, 22, 36, 0.64),
  );

  static const StudioThemeColors dark = StudioThemeColors(
    scaffoldBg: Color(0xFF0B0D12),
    hudBg: Color(0xFF0B0D12),
    diceStageCenter: Color(0xFF211117),
    diceStageEdge: Color(0xFF0B0D12),
    coinStageCenter: Color(0xFF10192D),
    coinStageEdge: Color(0xFF0B0D12),
    diceWatermark: Color.fromRGBO(255, 198, 204, 0.11),
    coinWatermark: Color.fromRGBO(186, 214, 255, 0.11),
    diceBadgeBg: Color.fromRGBO(239, 68, 68, 0.18),
    diceBadgeText: Color(0xFFFCA5A5),
    coinBadgeBg: Color.fromRGBO(59, 130, 246, 0.18),
    coinBadgeText: Color(0xFF93C5FD),
    pillBg: Color.fromRGBO(25, 30, 41, 0.86),
    pillActiveBg: Color.fromRGBO(255, 255, 255, 0.14),
    pillBorder: Color.fromRGBO(255, 255, 255, 0.13),
    divider: Color.fromRGBO(255, 255, 255, 0.10),
    adBg: Color(0xFF080A0F),
    textPrimary: Color(0xFFF3F5FA),
    textMuted: Color.fromRGBO(243, 245, 250, 0.68),
  );

  /// Resolves [StudioThemeColors] from context with a brightness-aware fallback.
  static StudioThemeColors of(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return theme.extension<StudioThemeColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  StudioThemeColors copyWith({
    Color? scaffoldBg,
    Color? hudBg,
    Color? diceStageCenter,
    Color? diceStageEdge,
    Color? coinStageCenter,
    Color? coinStageEdge,
    Color? diceWatermark,
    Color? coinWatermark,
    Color? diceBadgeBg,
    Color? diceBadgeText,
    Color? coinBadgeBg,
    Color? coinBadgeText,
    Color? pillBg,
    Color? pillActiveBg,
    Color? pillBorder,
    Color? divider,
    Color? adBg,
    Color? textPrimary,
    Color? textMuted,
  }) {
    return StudioThemeColors(
      scaffoldBg: scaffoldBg ?? this.scaffoldBg,
      hudBg: hudBg ?? this.hudBg,
      diceStageCenter: diceStageCenter ?? this.diceStageCenter,
      diceStageEdge: diceStageEdge ?? this.diceStageEdge,
      coinStageCenter: coinStageCenter ?? this.coinStageCenter,
      coinStageEdge: coinStageEdge ?? this.coinStageEdge,
      diceWatermark: diceWatermark ?? this.diceWatermark,
      coinWatermark: coinWatermark ?? this.coinWatermark,
      diceBadgeBg: diceBadgeBg ?? this.diceBadgeBg,
      diceBadgeText: diceBadgeText ?? this.diceBadgeText,
      coinBadgeBg: coinBadgeBg ?? this.coinBadgeBg,
      coinBadgeText: coinBadgeText ?? this.coinBadgeText,
      pillBg: pillBg ?? this.pillBg,
      pillActiveBg: pillActiveBg ?? this.pillActiveBg,
      pillBorder: pillBorder ?? this.pillBorder,
      divider: divider ?? this.divider,
      adBg: adBg ?? this.adBg,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
    );
  }

  @override
  StudioThemeColors lerp(covariant StudioThemeColors? other, double t) {
    if (other is! StudioThemeColors) return this;
    return StudioThemeColors(
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t)!,
      hudBg: Color.lerp(hudBg, other.hudBg, t)!,
      diceStageCenter: Color.lerp(diceStageCenter, other.diceStageCenter, t)!,
      diceStageEdge: Color.lerp(diceStageEdge, other.diceStageEdge, t)!,
      coinStageCenter: Color.lerp(coinStageCenter, other.coinStageCenter, t)!,
      coinStageEdge: Color.lerp(coinStageEdge, other.coinStageEdge, t)!,
      diceWatermark: Color.lerp(diceWatermark, other.diceWatermark, t)!,
      coinWatermark: Color.lerp(coinWatermark, other.coinWatermark, t)!,
      diceBadgeBg: Color.lerp(diceBadgeBg, other.diceBadgeBg, t)!,
      diceBadgeText: Color.lerp(diceBadgeText, other.diceBadgeText, t)!,
      coinBadgeBg: Color.lerp(coinBadgeBg, other.coinBadgeBg, t)!,
      coinBadgeText: Color.lerp(coinBadgeText, other.coinBadgeText, t)!,
      pillBg: Color.lerp(pillBg, other.pillBg, t)!,
      pillActiveBg: Color.lerp(pillActiveBg, other.pillActiveBg, t)!,
      pillBorder: Color.lerp(pillBorder, other.pillBorder, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      adBg: Color.lerp(adBg, other.adBg, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
    );
  }
}

/// Builds light and dark [ThemeData] configured with [StudioThemeColors].
class AppTheme {
  static ThemeData buildLight() {
    const StudioThemeColors colors = StudioThemeColors.light;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Manrope',
      scaffoldBackgroundColor: colors.scaffoldBg,
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF1D4ED8),
        secondary: Color(0xFFB91C1C),
        surface: Color(0xFFF3F4F8),
        onSurface: Color(0xFF111624),
      ),
      extensions: const <ThemeExtension<dynamic>>[colors],
    );
  }

  static ThemeData buildDark() {
    const StudioThemeColors colors = StudioThemeColors.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: 'Manrope',
      scaffoldBackgroundColor: colors.scaffoldBg,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF93C5FD),
        secondary: Color(0xFFFCA5A5),
        surface: Color(0xFF0B0D12),
        onSurface: Color(0xFFF3F5FA),
      ),
      extensions: const <ThemeExtension<dynamic>>[colors],
    );
  }
}
