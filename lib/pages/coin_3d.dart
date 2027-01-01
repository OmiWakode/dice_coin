import 'package:dice_coin/helpers/haptic_helper.dart';
import 'package:dice_coin/widgets/physics_engine_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Coin3DScreen extends StatefulWidget {
  final bool isExpanded;
  final bool showButton;
  final double? viewportHeight;
  final bool hapticsEnabled;
  final ValueChanged<String>? onResult;

  const Coin3DScreen({
    super.key,
    required this.isExpanded,
    required this.showButton,
    this.viewportHeight,
    this.hapticsEnabled = true,
    this.onResult,
  });

  @override
  State<Coin3DScreen> createState() => _Coin3DScreenState();
}

class _Coin3DScreenState extends State<Coin3DScreen> {
  late WebViewController _controller;
  String _result = "";
  double _opacity = 1.0;
  bool _isFlipping = false;
  bool _isPageReady = false;
  Brightness? _syncedBrightness;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'CoinChannel',
        onMessageReceived: (JavaScriptMessage message) {
          if (!mounted) return;
          if (message.message == "READY") {
            setState(() => _isPageReady = true);
            _syncThemeState();
            _syncPausedState();
          } else if (HapticHelper.tryHandleImpactMessage(
            message.message,
            enabled: widget.isExpanded && widget.hapticsEnabled,
            maxSpeed: 56.0,
            surface: HapticSurface.coin,
          )) {
            return;
          } else {
            // "HEADS" or "TAILS"
            setState(() {
              _result = message.message;
              _opacity = 1.0;
              _isFlipping = false;
            });
            widget.onResult?.call(message.message);
          }
        },
      )
      ..loadFlutterAsset('assets/coin_engine.html');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final Brightness brightness = Theme.of(context).brightness;
    if (_syncedBrightness != brightness) {
      _syncedBrightness = brightness;
      _syncThemeState(brightness: brightness);
    }
  }

  @override
  void didUpdateWidget(covariant Coin3DScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showButton != widget.showButton) {
      _syncPausedState();
    }
  }

  void _syncPausedState() {
    PhysicsWebViewBridge.syncPaused(
      _controller,
      isReady: _isPageReady,
      paused: widget.showButton,
    );
  }

  void _syncThemeState({Brightness? brightness}) {
    final Brightness target =
        brightness ?? _syncedBrightness ?? Theme.of(context).brightness;
    _syncedBrightness = target;
    PhysicsWebViewBridge.syncTheme(
      _controller,
      isReady: _isPageReady,
      brightness: target,
    );
  }

  void _flipCoin() {
    if (_isPageReady) {
      if (widget.hapticsEnabled) {
        HapticHelper.prepare(surface: HapticSurface.coin);
      }
      _controller.runJavaScript('throwCoin();');
      setState(() {
        _result = "";
        _opacity = 0.0;
        _isFlipping = true;
      });
    }
  }

  String _buildBadgeText() {
    if (!widget.isExpanded) return 'Sapphire Coin';
    if (_isFlipping) return 'Flipping…';
    if (_result.isNotEmpty) return 'Result · $_result';
    return 'Tap anywhere to flip';
  }

  String _buildCollapsedLabel() {
    if (_result.isNotEmpty) return 'Coin Arena · Last: $_result';
    return 'Coin Arena';
  }

  @override
  Widget build(BuildContext context) {
    return PhysicsEnginePanel(
      controller: _controller,
      isExpanded: widget.isExpanded,
      showButton: widget.showButton,
      opacity: _opacity,
      displayText: widget.isExpanded ? _result : 'COIN',
      collapseIcon: Icons.arrow_drop_up_rounded,
      onTap: _flipCoin,
      viewportHeight: widget.viewportHeight,
      zoneKind: StudioZoneKind.coin,
      badgeText: _buildBadgeText(),
      collapsedLabel: _buildCollapsedLabel(),
    );
  }
}
