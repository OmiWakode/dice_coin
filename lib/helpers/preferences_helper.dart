import 'package:dice_coin/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Persisted user preferences for theme mode and collision haptics.
class AppPreferences {
  final AppThemePreference themePreference;
  final bool hapticsEnabled;

  const AppPreferences({
    this.themePreference = AppThemePreference.system,
    this.hapticsEnabled = true,
  });
}

/// Persists theme and haptics settings through a lightweight platform channel,
/// falling back safely when running in tests or unsupported platforms.
class PreferencesHelper {
  static const String channelName = 'cheeseball.dice_coin/preferences';
  static const MethodChannel _channel = MethodChannel(channelName);

  static bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Loads saved preferences from native storage, or returns defaults.
  static Future<AppPreferences> load() async {
    if (!_isMobilePlatform) {
      return const AppPreferences();
    }
    try {
      final Map<Object?, Object?>? data = await _channel
          .invokeMapMethod<Object?, Object?>('load');
      if (data == null) return const AppPreferences();
      return AppPreferences(
        themePreference: AppThemePreference.fromStorage(
          data['themeMode'] as String?,
        ),
        hapticsEnabled: (data['hapticsEnabled'] as bool?) ?? true,
      );
    } on MissingPluginException {
      return const AppPreferences();
    } on PlatformException {
      return const AppPreferences();
    }
  }

  /// Persists [themePreference] if supplied.
  static Future<void> saveThemePreference(AppThemePreference preference) async {
    if (!_isMobilePlatform) return;
    try {
      await _channel.invokeMethod<void>('save', <String, Object>{
        'themeMode': preference.name,
      });
    } on MissingPluginException {
      // Ignore when native handler is unavailable (e.g. unit/widget tests).
    } on PlatformException {
      // Ignore transient platform persistence errors.
    }
  }

  /// Persists [hapticsEnabled] preference.
  static Future<void> saveHapticsEnabled(bool enabled) async {
    if (!_isMobilePlatform) return;
    try {
      await _channel.invokeMethod<void>('save', <String, Object>{
        'hapticsEnabled': enabled,
      });
    } on MissingPluginException {
      // Ignore when native handler is unavailable (e.g. unit/widget tests).
    } on PlatformException {
      // Ignore transient platform persistence errors.
    }
  }
}
