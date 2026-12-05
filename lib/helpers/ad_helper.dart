import 'package:flutter/foundation.dart';

class AdHelper {
  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static String get bannerAdUnitId {
    if (kDebugMode) {
      // These are Google's official Test Ad Unit IDs for Banners
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        return 'ca-app-pub-3940256099942544/6300978111';
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        return 'ca-app-pub-3940256099942544/2934735716';
      } else {
        throw UnsupportedError('Unsupported platform');
      }
    } else {
      // These are your REAL AdMob IDs used in production
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        return 'ca-app-pub-8894765085338482/8178060530';
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        // TODO: Replace with production iOS AdMob banner unit ID before iOS release.
        return 'ca-app-pub-3940256099942544/2934735716';
      } else {
        throw UnsupportedError('Unsupported platform');
      }
    }
  }

// You can create similar getters for Interstitial, Rewarded, etc.
}