import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Identifies the simulated object so native haptics can match its feel.
enum HapticSurface { coin, dice }

/// Maps physics collision impact speeds to variable-intensity platform haptics.
class HapticHelper {
  static const String impactPrefix = 'IMPACT:';
  static const String channelName = 'cheeseball.dice_coin/haptics';
  static const MethodChannel _channel = MethodChannel(channelName);

  /// Parses an `"IMPACT:<speed>"` message from the WebView channel, or `null`
  /// if [message] is not an impact event.
  static double? parseImpactSpeed(String message) {
    if (!message.startsWith(impactPrefix)) return null;
    return double.tryParse(message.substring(impactPrefix.length));
  }

  /// Maps a physics collision [speed] to a normalized haptic intensity in
  /// `[0.38, 1.0]`, returning `0.0` for impacts below [minSpeed].
  static double normalizeIntensity(
    double speed, {
    double minSpeed = 0.9,
    double maxSpeed = 24.0,
  }) {
    if (!speed.isFinite || speed < minSpeed || maxSpeed <= minSpeed) {
      return 0.0;
    }
    final double linear = ((speed - minSpeed) / (maxSpeed - minSpeed)).clamp(
      0.0,
      1.0,
    );
    return 0.38 + 0.62 * math.sqrt(linear);
  }

  /// Synchronously checks if [message] is an `"IMPACT:..."` event and, when
  /// [enabled] is `true`, triggers a speed-scaled haptic without blocking.
  ///
  /// Returns `true` for any `"IMPACT:..."` message so callers never treat it as
  /// a throw result.
  static bool tryHandleImpactMessage(
    String message, {
    bool enabled = true,
    double maxSpeed = 24.0,
    HapticSurface surface = HapticSurface.dice,
  }) {
    final double? speed = parseImpactSpeed(message);
    if (speed == null) return false;
    if (!enabled) return true;

    final double intensity = normalizeIntensity(speed, maxSpeed: maxSpeed);
    if (intensity > 0) {
      unawaited(triggerImpact(intensity, surface: surface));
    }
    return true;
  }

  /// Pre-warms native haptic generators right as a throw or flip begins.
  static Future<void> prepare({
    HapticSurface surface = HapticSurface.dice,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      await _channel.invokeMethod<bool>(
        'prepare',
        <String, String>{'kind': surface.name},
      );
    } on MissingPluginException {
      // Optional native pre-warm; ignore when handler is absent.
    } on PlatformException {
      // Optional native pre-warm; ignore when unavailable.
    }
  }

  /// Triggers a collision haptic at normalized [intensity] (`0.0..1.0`).
  static Future<void> triggerImpact(
    double intensity, {
    HapticSurface surface = HapticSurface.dice,
  }) async {
    if (!intensity.isFinite || intensity <= 0) return;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    final double clamped = intensity.clamp(0.05, 1.0);
    try {
      final bool? handled = await _channel.invokeMethod<bool>(
        'impact',
        <String, Object>{
          'intensity': clamped,
          'kind': surface.name,
        },
      );
      if (handled == true) return;
    } on MissingPluginException {
      // Fall through to Flutter's discrete HapticFeedback presets.
    } on PlatformException {
      // Fall through to Flutter's discrete HapticFeedback presets.
    }

    if (clamped < 0.35) {
      await HapticFeedback.lightImpact();
    } else if (clamped < 0.70) {
      await HapticFeedback.mediumImpact();
    } else {
      await HapticFeedback.heavyImpact();
    }
  }
}
