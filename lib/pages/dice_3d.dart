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

  const RealPhysicsDiceScreen({
    super.key,
    required this.isExpanded,
    required this.showButton,
    this.viewportHeight,
  });

  @override
  State<RealPhysicsDiceScreen> createState() => _RealPhysicsDiceScreenState();
}

class _RealPhysicsDiceScreenState extends State<RealPhysicsDiceScreen> {
  late WebViewController _controller;
  String _result = "";
  double _opacity = 1.0;
  bool _isPageReady = false;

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
            _syncPausedState();
            // 4. The HTML is ready, now we inject the model
            _injectDiceModel();
          } else if (HapticHelper.tryHandleImpactMessage(
            message.message,
            enabled: widget.isExpanded,
            maxSpeed: 22.0,
            surface: HapticSurface.dice,
          )) {
            return;
          } else {
            // It's a dice result
            setState(() {
              _result = message.message;
              _opacity = 1.0;
            });
          }
        },
      )
      ..loadFlutterAsset('assets/dice_engine.html')
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) {
            if (!mounted) return;
            setState(() => _isPageReady = true);
            _syncPausedState();
          },
        ),
      );
  }

  @override
  void didUpdateWidget(covariant RealPhysicsDiceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showButton != widget.showButton) {
      _syncPausedState();
    }
  }

  void _syncPausedState() {
    if (!_isPageReady) return;
    _controller.runJavaScript('window.setPaused?.(${widget.showButton});');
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
      HapticHelper.prepare(surface: HapticSurface.dice);
      _controller.runJavaScript('throwDice();');
      setState(() {
        _result = "";
        _opacity = 0.0;
      });
    }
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
    );
  }
}
