import 'dart:async';
import 'package:dice_coin/helpers/ad_helper.dart';
import 'package:dice_coin/helpers/preferences_helper.dart';
import 'package:dice_coin/pages/coin_3d.dart';
import 'package:dice_coin/pages/dice_3d.dart';
import 'package:dice_coin/theme/app_theme.dart';
import 'package:dice_coin/widgets/studio_hud.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Required for plugins to initialize before runApp
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize AdMob on supported mobile platforms
  if (AdHelper.isSupported) {
    MobileAds.instance.initialize();
  }

  runApp(const DiceCoinApp());
}

/// Root application widget managing Light/Dark/System theme and haptics settings.
class DiceCoinApp extends StatefulWidget {
  const DiceCoinApp({super.key});

  @override
  State<DiceCoinApp> createState() => _DiceCoinAppState();
}

class _DiceCoinAppState extends State<DiceCoinApp> {
  AppThemePreference _themePreference = AppThemePreference.system;
  bool _hapticsEnabled = true;
  bool _themeOverriddenBeforeLoad = false;
  bool _hapticsOverriddenBeforeLoad = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final AppPreferences prefs = await PreferencesHelper.load();
    if (!mounted) return;
    if (_themeOverriddenBeforeLoad && _hapticsOverriddenBeforeLoad) return;
    setState(() {
      if (!_themeOverriddenBeforeLoad) {
        _themePreference = prefs.themePreference;
      }
      if (!_hapticsOverriddenBeforeLoad) {
        _hapticsEnabled = prefs.hapticsEnabled;
      }
    });
  }

  void _cycleTheme() {
    _themeOverriddenBeforeLoad = true;
    final AppThemePreference next = _themePreference.next;
    setState(() => _themePreference = next);
    unawaited(PreferencesHelper.saveThemePreference(next));
  }

  void _toggleHaptics() {
    _hapticsOverriddenBeforeLoad = true;
    final bool next = !_hapticsEnabled;
    setState(() => _hapticsEnabled = next);
    unawaited(PreferencesHelper.saveHapticsEnabled(next));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.buildLight(),
      darkTheme: AppTheme.buildDark(),
      themeMode: _themePreference.themeMode,
      home: AnimatedButtonsScreen(
        themePreference: _themePreference,
        onCycleTheme: _cycleTheme,
        hapticsEnabled: _hapticsEnabled,
        onToggleHaptics: _toggleHaptics,
      ),
    );
  }
}

class AnimatedButtonsScreen extends StatefulWidget {
  final AppThemePreference? themePreference;
  final VoidCallback? onCycleTheme;
  final bool? hapticsEnabled;
  final VoidCallback? onToggleHaptics;

  const AnimatedButtonsScreen({
    super.key,
    this.themePreference,
    this.onCycleTheme,
    this.hapticsEnabled,
    this.onToggleHaptics,
  });

  @override
  State<AnimatedButtonsScreen> createState() => _AnimatedButtonsScreenState();
}

class _AnimatedButtonsScreenState extends State<AnimatedButtonsScreen> {
  static const int _maxHistory = 4;
  static const double _separatorHeight = 1;
  static const Duration _animDuration = Duration(milliseconds: 250);

  // 0 = Both half, 1 = Dice expanded, 2 = Coin expanded
  int _expandedIndex = 0;
  final GlobalKey _diceKey = GlobalKey();
  final GlobalKey _coinKey = GlobalKey();
  final List<RollHistoryEntry> _history = <RollHistoryEntry>[];

  // Fallback local state when AnimatedButtonsScreen is mounted standalone (e.g. tests).
  AppThemePreference _localThemePreference = AppThemePreference.system;
  bool _localHapticsEnabled = true;

  // --- AD VARIABLES ---
  BannerAd? _bannerAd;
  bool _isAdLoaded = false;

  AppThemePreference get _effectiveThemePreference =>
      widget.themePreference ?? _localThemePreference;

  bool get _effectiveHapticsEnabled =>
      widget.hapticsEnabled ?? _localHapticsEnabled;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    if (!AdHelper.isSupported) return;
    _bannerAd = BannerAd(
      adUnitId: AdHelper.bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner, // Standard 320x50 banner
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          debugPrint('BannerAd failed to load: $err');
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose(); // Prevent memory leaks
    super.dispose();
  }

  void _toggleExpand(int index) {
    setState(() {
      if (_expandedIndex != 0) {
        _expandedIndex = 0;
      } else {
        _expandedIndex = (_expandedIndex == index) ? 0 : index;
      }
    });
  }

  void _recordResult(String raw, {required bool isDice}) {
    final RollHistoryEntry entry = RollHistoryEntry.fromEngineResult(
      raw,
      isDice: isDice,
    );
    setState(() {
      _history.insert(0, entry);
      if (_history.length > _maxHistory) {
        _history.removeRange(_maxHistory, _history.length);
      }
    });
  }

  void _handleCycleTheme() {
    if (widget.onCycleTheme != null) {
      widget.onCycleTheme!();
    } else {
      setState(() => _localThemePreference = _localThemePreference.next);
    }
  }

  void _handleToggleHaptics() {
    if (widget.onToggleHaptics != null) {
      widget.onToggleHaptics!();
    } else {
      setState(() => _localHapticsEnabled = !_localHapticsEnabled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool overrideLocalTheme =
        widget.themePreference == null &&
        _localThemePreference != AppThemePreference.system;

    if (overrideLocalTheme) {
      return Theme(
        data: _localThemePreference == AppThemePreference.dark
            ? AppTheme.buildDark()
            : AppTheme.buildLight(),
        child: Builder(builder: _buildContent),
      );
    }
    return _buildContent(context);
  }

  Widget _buildContent(BuildContext context) {
    final StudioThemeColors studio = StudioThemeColors.of(context);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
      statusBarColor: studio.hudBg,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor:
          _isAdLoaded && _bannerAd != null ? studio.adBg : studio.scaffoldBg,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: studio.scaffoldBg,
        body: SafeArea(
          child: Column(
            children: [
              StudioHud(
                history: List<RollHistoryEntry>.unmodifiable(_history),
                hapticsEnabled: _effectiveHapticsEnabled,
                themePreference: _effectiveThemePreference,
                onToggleHaptics: _handleToggleHaptics,
                onCycleTheme: _handleCycleTheme,
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final double expandedViewportHeight =
                        constraints.maxHeight * 0.9;
                    final double targetTopFraction = switch (_expandedIndex) {
                      1 => 0.9,
                      2 => 0.1,
                      _ => 0.5,
                    };

                    final Widget dice = RealPhysicsDiceScreen(
                      showButton: _expandedIndex == 2,
                      isExpanded: _expandedIndex == 1,
                      viewportHeight: expandedViewportHeight,
                      hapticsEnabled: _effectiveHapticsEnabled,
                      onResult: (String result) =>
                          _recordResult(result, isDice: true),
                      key: _diceKey,
                    );

                    final Widget coin = Coin3DScreen(
                      showButton: _expandedIndex == 1,
                      isExpanded: _expandedIndex == 2,
                      viewportHeight: expandedViewportHeight,
                      hapticsEnabled: _effectiveHapticsEnabled,
                      onResult: (String result) =>
                          _recordResult(result, isDice: false),
                      key: _coinKey,
                    );

                    return TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: targetTopFraction),
                      duration: _animDuration,
                      curve: Curves.easeInOut,
                      builder: (
                        BuildContext context,
                        double topFraction,
                        Widget? _,
                      ) {
                        final int topFlex =
                            (topFraction * 10000).round().clamp(1, 9999);
                        return Column(
                          children: [
                            Expanded(
                              flex: topFlex,
                              child: ClipRect(
                                child: ColoredBox(
                                  color: studio.scaffoldBg,
                                  child: InkWell(
                                    onTap: () => _toggleExpand(1),
                                    child: IgnorePointer(
                                      ignoring: _expandedIndex != 1,
                                      child: dice,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_expandedIndex == 0)
                              Container(
                                width: double.infinity,
                                height: _separatorHeight,
                                color: studio.divider,
                              ),
                            Expanded(
                              flex: 10000 - topFlex,
                              child: ClipRect(
                                child: ColoredBox(
                                  color: studio.scaffoldBg,
                                  child: InkWell(
                                    onTap: () => _toggleExpand(2),
                                    child: IgnorePointer(
                                      ignoring: _expandedIndex != 2,
                                      child: coin,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
              if (_isAdLoaded && _bannerAd != null)
                Container(
                  width: double.infinity,
                  height: _bannerAd!.size.height.toDouble() + 1,
                  decoration: BoxDecoration(
                    color: studio.adBg,
                    border: Border(
                      top: BorderSide(color: studio.divider, width: 1),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
