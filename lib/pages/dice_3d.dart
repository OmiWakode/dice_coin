import 'dart:convert'; // For base64Encode
import 'dart:isolate';
import 'package:dice_coin/helpers/haptic_helper.dart';
import 'package:dice_coin/widgets/physics_engine_panel.dart';
import 'package:flutter/services.dart'; // For rootBundle
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class RealPhysicsDiceScreen extends StatefulWidget {
  final bool isExpanded;
  final bool showButton;
  final double? viewportHeight;
  final bool hapticsEnabled;
  final ValueChanged<String>? onResult;

  const RealPhysicsDiceScreen({
    super.key,
    required this.isExpanded,
    required this.showButton,
    this.viewportHeight,
    this.hapticsEnabled = true,
    this.onResult,
  });

  @override
  State<RealPhysicsDiceScreen> createState() => _RealPhysicsDiceScreenState();
}

class _RealPhysicsDiceScreenState extends State<RealPhysicsDiceScreen> {
  late WebViewController _controller;
  String _result = "";
  double _opacity = 1.0;
  bool _isRolling = false;
  bool _isPageReady = false;
  Brightness? _syncedBrightness;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0x00000000)) // Transparent
      ..addJavaScriptChannel(
        'DiceChannel',
        onMessageReceived: (JavaScriptMessage message) {
          if (!mounted) return;
          if (message.message == "READY") {
            _isPageReady = true;
            _syncThemeState();
            _syncPausedState();
            // 4. The HTML is ready, now we inject the model
            _injectDiceModel();
          } else if (HapticHelper.tryHandleImpactMessage(
            message.message,
            enabled: widget.isExpanded && widget.hapticsEnabled,
            maxSpeed: 42.0,
            surface: HapticSurface.dice,
          )) {
            return;
          } else {
            // It's a dice result
            setState(() {
              _result = message.message;
              _opacity = 1.0;
              _isRolling = false;
            });
            widget.onResult?.call(message.message);
          }
        },
      )
      ..loadFlutterAsset('assets/dice_engine.html')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            if (!mounted) return;
            setState(() => _isPageReady = true);
            _syncThemeState();
            _syncPausedState();
          },
        ),
      );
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
  void didUpdateWidget(covariant RealPhysicsDiceScreen oldWidget) {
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

  // Reads the binary GLB file and sends it to JS as a string
  Future<void> _injectDiceModel() async {
    try {
      final ByteData data = await rootBundle.load('assets/dice.glb');
      final Uint8List bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final String base64String = await Isolate.run(() => base64Encode(bytes));
      if (!mounted) return;

      // Call the JS function defined in the HTML
      await _controller.runJavaScript("window.loadDiceFromBase64('$base64String');");
    } catch (e) {
      debugPrint("Error loading dice asset: $e");
    }
  }

  void _throwDice() {
    if (_isPageReady) {
      if (widget.hapticsEnabled) {
        HapticHelper.prepare(surface: HapticSurface.dice);
      }
      _controller.runJavaScript('throwDice();');
      setState(() {
        _result = "";
        _opacity = 0.0;
        _isRolling = true;
      });
    }
  }

  String _buildBadgeText() {
    if (!widget.isExpanded) return 'D6 Glass Die';
    if (_isRolling) return 'Rolling…';
    if (_result.isNotEmpty) return 'Result · $_result';
    return 'Tap anywhere to roll';
  }

  String _buildCollapsedLabel() {
    if (_result.isNotEmpty) return 'Dice Arena · Last: $_result';
    return 'Dice Arena';
  }

  @override
  Widget build(BuildContext context) {
    return PhysicsEnginePanel(
      controller: _controller,
      isExpanded: widget.isExpanded,
      showButton: widget.showButton,
      opacity: _opacity,
      displayText: widget.isExpanded ? _result : 'DICE',
      collapseIcon: Icons.arrow_drop_down_rounded,
      onTap: _throwDice,
      viewportHeight: widget.viewportHeight,
      zoneKind: StudioZoneKind.dice,
      badgeText: _buildBadgeText(),
      collapsedLabel: _buildCollapsedLabel(),
    );
  }
}
