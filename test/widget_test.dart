import 'dart:async';

import 'package:dice_coin/helpers/ad_helper.dart';
import 'package:dice_coin/helpers/haptic_helper.dart';
import 'package:dice_coin/helpers/preferences_helper.dart';
import 'package:dice_coin/main.dart';
import 'package:dice_coin/pages/coin_3d.dart';
import 'package:dice_coin/pages/dice_3d.dart';
import 'package:dice_coin/theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

class _FakeWebViewPlatform extends WebViewPlatform {
  final List<_FakePlatformWebViewController> controllers = [];

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    return _FakePlatformNavigationDelegate(params);
  }

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    final controller = _FakePlatformWebViewController(params);
    controllers.add(controller);
    return controller;
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return _FakePlatformWebViewWidget(params);
  }
}

class _FakePlatformNavigationDelegate extends PlatformNavigationDelegate {
  _FakePlatformNavigationDelegate(super.params) : super.implementation();

  PageEventCallback? onPageFinished;

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {
    this.onPageFinished = onPageFinished;
  }
}

class _FakePlatformWebViewController extends PlatformWebViewController {
  _FakePlatformWebViewController(super.params) : super.implementation();

  final List<String> loadedAssets = [];
  final List<String> executedJavaScript = [];
  final Map<String, JavaScriptChannelParams> channels = {};
  _FakePlatformNavigationDelegate? navigationDelegate;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {
    channels[javaScriptChannelParams.name] = javaScriptChannelParams;
  }

  @override
  Future<void> loadFlutterAsset(String key) async {
    loadedAssets.add(key);
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {
    navigationDelegate = handler as _FakePlatformNavigationDelegate;
  }

  @override
  Future<void> runJavaScript(String javaScript) async {
    executedJavaScript.add(javaScript);
  }
}

class _FakePlatformWebViewWidget extends PlatformWebViewWidget {
  _FakePlatformWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeWebViewPlatform fakeWebViewPlatform;
  const adChannelName = 'plugins.flutter.io/google_mobile_ads';

  setUp(() {
    fakeWebViewPlatform = _FakeWebViewPlatform();
    WebViewPlatform.instance = fakeWebViewPlatform;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          adChannelName,
          (ByteData? message) async =>
              const StandardMethodCodec().encodeSuccessEnvelope(null),
        );
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adChannelName, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(HapticHelper.channelName),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(PreferencesHelper.channelName),
          null,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('AppThemePreference cycles system -> light -> dark -> system', () {
    expect(AppThemePreference.system.next, AppThemePreference.light);
    expect(AppThemePreference.light.next, AppThemePreference.dark);
    expect(AppThemePreference.dark.next, AppThemePreference.system);

    expect(AppThemePreference.fromStorage('light'), AppThemePreference.light);
    expect(AppThemePreference.fromStorage('dark'), AppThemePreference.dark);
    expect(AppThemePreference.fromStorage('unknown'), AppThemePreference.system);
  });

  test('PreferencesHelper loads defaults and persists via platform channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    // MissingPluginException falls back safely to defaults.
    final fallbackPrefs = await PreferencesHelper.load();
    expect(fallbackPrefs.themePreference, AppThemePreference.system);
    expect(fallbackPrefs.hapticsEnabled, isTrue);

    final savedPayloads = <Map<String, Object?>>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(PreferencesHelper.channelName),
          (MethodCall call) async {
            if (call.method == 'load') {
              return <String, Object>{
                'themeMode': 'dark',
                'hapticsEnabled': false,
              };
            }
            if (call.method == 'save') {
              savedPayloads.add(
                Map<String, Object?>.from(call.arguments as Map),
              );
              return null;
            }
            return null;
          },
        );

    final loaded = await PreferencesHelper.load();
    expect(loaded.themePreference, AppThemePreference.dark);
    expect(loaded.hapticsEnabled, isFalse);

    await PreferencesHelper.saveThemePreference(AppThemePreference.light);
    await PreferencesHelper.saveHapticsEnabled(true);
    expect(savedPayloads, [
      <String, Object?>{'themeMode': 'light'},
      <String, Object?>{'hapticsEnabled': true},
    ]);
  });

  test('AdHelper returns valid AdMob unit IDs for Android and iOS', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(AdHelper.isSupported, isTrue);
    expect(AdHelper.bannerAdUnitId, startsWith('ca-app-pub-'));

    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(AdHelper.isSupported, isTrue);
    expect(AdHelper.bannerAdUnitId, startsWith('ca-app-pub-'));

    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    expect(AdHelper.isSupported, isFalse);
    expect(() => AdHelper.bannerAdUnitId, throwsUnsupportedError);
  });

  test('HapticHelper parses impact speed and scales intensity monotonically', () {
    expect(HapticHelper.parseImpactSpeed('IMPACT:14.25'), 14.25);
    expect(HapticHelper.parseImpactSpeed('HEADS'), isNull);
    expect(HapticHelper.parseImpactSpeed('IMPACT:invalid'), isNull);

    expect(HapticHelper.normalizeIntensity(0.4), 0.0);
    expect(HapticHelper.normalizeIntensity(double.nan), 0.0);

    final low = HapticHelper.normalizeIntensity(2.0);
    final mid = HapticHelper.normalizeIntensity(10.0);
    final high = HapticHelper.normalizeIntensity(24.0);
    expect(low, greaterThanOrEqualTo(0.38));
    expect(mid, greaterThan(low));
    expect(high, greaterThan(mid));
    expect(high, 1.0);
  });

  test('HapticHelper invokes native channel and falls back to HapticFeedback', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final nativeCalls = <Map<String, Object?>>[];
    final platformHaptics = <String>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(HapticHelper.channelName),
          (MethodCall call) async {
            if (call.method == 'prepare' || call.method == 'impact') {
              nativeCalls.add(<String, Object?>{
                'method': call.method,
                ...Map<String, Object?>.from(call.arguments as Map),
              });
              return true;
            }
            return null;
          },
        );

    await HapticHelper.prepare(surface: HapticSurface.coin);
    await HapticHelper.triggerImpact(0.8, surface: HapticSurface.coin);
    await HapticHelper.triggerImpact(0.4, surface: HapticSurface.dice);
    expect(nativeCalls, [
      <String, Object?>{'method': 'prepare', 'kind': 'coin'},
      <String, Object?>{'method': 'impact', 'intensity': 0.8, 'kind': 'coin'},
      <String, Object?>{'method': 'impact', 'intensity': 0.4, 'kind': 'dice'},
    ]);

    // When native returns false, HapticHelper falls back to tiered HapticFeedback
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel(HapticHelper.channelName),
          (MethodCall call) async => false,
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            platformHaptics.add(call.arguments as String);
          }
          return null;
        });

    await HapticHelper.triggerImpact(0.2);
    await HapticHelper.triggerImpact(0.5);
    await HapticHelper.triggerImpact(0.9);
    expect(platformHaptics, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.heavyImpact',
    ]);
  });

  testWidgets(
    'AnimatedButtonsScreen starts split and toggles dice/coin',
    variant: TargetPlatformVariant.only(TargetPlatform.android),
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: AnimatedButtonsScreen()));
    await tester.pump();

    expect(find.text('DICE'), findsOneWidget);
    expect(find.text('COIN'), findsOneWidget);
    expect(
      fakeWebViewPlatform.controllers.expand((c) => c.loadedAssets),
      containsAll(<String>['assets/dice_engine.html', 'assets/coin_engine.html']),
    );

    final diceController = fakeWebViewPlatform.controllers[0];
    final coinController = fakeWebViewPlatform.controllers[1];
    diceController.navigationDelegate!.onPageFinished?.call('assets/dice_engine.html');
    coinController.channels['CoinChannel']!.onMessageReceived(
      const JavaScriptMessage(message: 'READY'),
    );
    await tester.pump();

    final initialHeights = tester
        .widgetList<OverflowBox>(find.byType(OverflowBox))
        .map((box) => box.maxHeight)
        .toList();
    expect(initialHeights.length, 2);

    // Tap top (DICE) InkWell to expand DICE and show collapse arrow on COIN
    await tester.tap(
      find.ancestor(
        of: find.byType(RealPhysicsDiceScreen),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_drop_up_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_drop_down_rounded), findsNothing);
    expect(coinController.executedJavaScript, contains('window.setPaused?.(true);'));
    expect(
      tester.widgetList<OverflowBox>(find.byType(OverflowBox)).map((b) => b.maxHeight).toList(),
      initialHeights,
    );

    // Tap collapsed COIN InkWell to return to 50/50 split
    await tester.tap(
      find.ancestor(
        of: find.byType(Coin3DScreen),
        matching: find.byType(InkWell),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_drop_up_rounded), findsNothing);
    expect(find.text('DICE'), findsOneWidget);
    expect(find.text('COIN'), findsOneWidget);
    expect(coinController.executedJavaScript.last, 'window.setPaused?.(false);');
    },
  );

  testWidgets('Coin3DScreen displays landed result and runs throwCoin', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Coin3DScreen(isExpanded: true, showButton: false),
        ),
      ),
    );

    final controller = fakeWebViewPlatform.controllers.single;
    expect(controller.loadedAssets, ['assets/coin_engine.html']);

    controller.channels['CoinChannel']!.onMessageReceived(
      const JavaScriptMessage(message: 'READY'),
    );
    await tester.pump();

    await tester.tap(find.byType(GestureDetector));
    await tester.pump();
    expect(controller.executedJavaScript, contains('throwCoin();'));

    controller.channels['CoinChannel']!.onMessageReceived(
      const JavaScriptMessage(message: 'HEADS'),
    );
    await tester.pumpAndSettle();

    expect(find.text('HEADS'), findsOneWidget);
  });

  testWidgets('RealPhysicsDiceScreen displays rolled face and runs throwDice', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RealPhysicsDiceScreen(isExpanded: true, showButton: false),
        ),
      ),
    );

    final controller = fakeWebViewPlatform.controllers.single;
    expect(controller.loadedAssets, ['assets/dice_engine.html']);

    controller.navigationDelegate!.onPageFinished?.call('assets/dice_engine.html');
    await tester.pump();

    await tester.tap(find.byType(GestureDetector));
    await tester.pump();
    expect(controller.executedJavaScript, contains('throwDice();'));

    controller.channels['DiceChannel']!.onMessageReceived(
      const JavaScriptMessage(message: '6'),
    );
    await tester.pumpAndSettle();

    expect(find.text('6'), findsOneWidget);
  });

  testWidgets(
    'Coin3DScreen and RealPhysicsDiceScreen dispatch collision haptics by speed',
    variant: TargetPlatformVariant.only(TargetPlatform.android),
    (WidgetTester tester) async {
      final recorded = <Map<String, Object?>>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel(HapticHelper.channelName),
            (MethodCall call) async {
              if (call.method == 'impact') {
                recorded.add(Map<String, Object?>.from(call.arguments as Map));
                return true;
              }
              return null;
            },
          );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Expanded(
                  child: Coin3DScreen(isExpanded: true, showButton: false),
                ),
                Expanded(
                  child: RealPhysicsDiceScreen(
                    isExpanded: false,
                    showButton: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      final coinController = fakeWebViewPlatform.controllers[0];
      final diceController = fakeWebViewPlatform.controllers[1];

      // Expanded Coin3DScreen fires scaled coin haptics for weak and strong impacts
      coinController.channels['CoinChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'IMPACT:2.50'),
      );
      coinController.channels['CoinChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'IMPACT:24.00'),
      );
      await tester.pump();

      expect(recorded.length, 2);
      expect(recorded[0]['kind'], 'coin');
      expect(recorded[1]['kind'], 'coin');
      expect(
        recorded[1]['intensity'] as double,
        greaterThan(recorded[0]['intensity'] as double),
      );
      expect(find.text('IMPACT:2.50'), findsNothing);
      expect(find.text('IMPACT:24.00'), findsNothing);

      // Collapsed RealPhysicsDiceScreen consumes IMPACT without triggering haptic or text
      diceController.channels['DiceChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'IMPACT:18.00'),
      );
      await tester.pump();
      expect(recorded.length, 2);
      expect(find.text('IMPACT:18.00'), findsNothing);
    },
  );

  testWidgets(
    'DiceCoinApp cycles theme modes, syncs 3D engines, mutes haptics, and tracks recent history',
    variant: TargetPlatformVariant.only(TargetPlatform.android),
    (WidgetTester tester) async {
      final savedPrefs = <Map<String, Object?>>[];
      final hapticCalls = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel(PreferencesHelper.channelName),
            (MethodCall call) async {
              if (call.method == 'load') {
                return <String, Object>{
                  'themeMode': 'light',
                  'hapticsEnabled': true,
                };
              }
              if (call.method == 'save') {
                savedPrefs.add(Map<String, Object?>.from(call.arguments as Map));
                return null;
              }
              return null;
            },
          );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel(HapticHelper.channelName),
            (MethodCall call) async {
              hapticCalls.add(call.method);
              return true;
            },
          );

      await tester.pumpWidget(const DiceCoinApp());
      await tester.pumpAndSettle();

      final diceController = fakeWebViewPlatform.controllers[0];
      final coinController = fakeWebViewPlatform.controllers[1];
      diceController.channels['DiceChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'READY'),
      );
      coinController.channels['CoinChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'READY'),
      );
      await tester.pump();

      // Loaded themePreference == light -> synced 'light' to both engines
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('D6 Glass Die'), findsOneWidget);
      expect(find.text('Sapphire Coin'), findsOneWidget);
      expect(find.text('Ready'), findsOneWidget);
      expect(
        diceController.executedJavaScript,
        contains("window.setTheme?.('light');"),
      );
      expect(
        coinController.executedJavaScript,
        contains("window.setTheme?.('light');"),
      );

      // Cycle Light -> Dark
      await tester.tap(find.byKey(const Key('theme-cycle-button')));
      await tester.pumpAndSettle();
      expect(find.text('Dark'), findsOneWidget);
      expect(savedPrefs.last, <String, Object?>{'themeMode': 'dark'});
      expect(
        diceController.executedJavaScript,
        contains("window.setTheme?.('dark');"),
      );
      expect(
        coinController.executedJavaScript,
        contains("window.setTheme?.('dark');"),
      );

      // Expand Dice, roll result, and verify recent history + themed collapse bar
      await tester.tap(
        find.ancestor(
          of: find.byType(RealPhysicsDiceScreen),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tap anywhere to roll'), findsOneWidget);
      expect(find.text('Coin Arena'), findsOneWidget);
      expect(find.text('Tap to split'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(RealPhysicsDiceScreen),
          matching: find.byType(GestureDetector),
        ),
      );
      await tester.pump();
      expect(find.text('Rolling…'), findsOneWidget);
      expect(hapticCalls, contains('prepare'));

      diceController.channels['DiceChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'IMPACT:12.00'),
      );
      diceController.channels['DiceChannel']!.onMessageReceived(
        const JavaScriptMessage(message: '5'),
      );
      await tester.pumpAndSettle();

      expect(hapticCalls, contains('impact'));
      expect(find.text('Result · 5'), findsOneWidget);
      expect(find.text('5'), findsNWidgets(2)); // Backdrop watermark + HUD chip

      // Mute haptics via Studio HUD and confirm collision impacts are ignored
      final int beforeMuteCount = hapticCalls.length;
      await tester.tap(find.byKey(const Key('haptics-toggle-button')));
      await tester.pumpAndSettle();
      expect(find.text('Muted'), findsOneWidget);
      expect(savedPrefs.last, <String, Object?>{'hapticsEnabled': false});

      diceController.channels['DiceChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'IMPACT:20.00'),
      );
      await tester.pump();
      expect(hapticCalls.length, beforeMuteCount);

      // Return to split and switch to Coin, verifying Coin history chip ('H')
      await tester.tap(
        find.ancestor(
          of: find.byType(Coin3DScreen),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.ancestor(
          of: find.byType(Coin3DScreen),
          matching: find.byType(InkWell),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dice Arena · Last: 5'), findsOneWidget);
      coinController.channels['CoinChannel']!.onMessageReceived(
        const JavaScriptMessage(message: 'HEADS'),
      );
      await tester.pumpAndSettle();
      expect(find.text('H'), findsOneWidget);
      expect(find.text('Result · HEADS'), findsOneWidget);
    },
  );

  testWidgets(
    'DiceCoinApp does not overwrite user toggles made before preferences load',
    variant: TargetPlatformVariant.only(TargetPlatform.android),
    (WidgetTester tester) async {
      final Completer<Map<String, Object>> loadCompleter =
          Completer<Map<String, Object>>();

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel(PreferencesHelper.channelName),
            (MethodCall call) async {
              if (call.method == 'load') {
                return loadCompleter.future;
              }
              return null;
            },
          );

      await tester.pumpWidget(const DiceCoinApp());
      await tester.pump();

      // User toggles theme (Auto -> Light) and haptics (On -> Muted) before load finishes
      await tester.tap(find.byKey(const Key('theme-cycle-button')));
      await tester.tap(find.byKey(const Key('haptics-toggle-button')));
      await tester.pump();

      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Muted'), findsOneWidget);

      // Delayed native load resolves with different values and must not clobber user choices
      loadCompleter.complete(<String, Object>{
        'themeMode': 'dark',
        'hapticsEnabled': true,
      });
      await tester.pumpAndSettle();

      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Muted'), findsOneWidget);
    },
  );
}
