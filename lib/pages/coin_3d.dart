import 'package:dice_coin/helpers/haptic_helper.dart';
import 'package:dice_coin/widgets/physics_engine_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Coin3DScreen extends StatefulWidget {
  final bool isExpanded;
  final bool showButton;
  final double? viewportHeight;

  const Coin3DScreen({
    super.key,
    required this.isExpanded,
    required this.showButton,
    this.viewportHeight,
  });

  @override
  State<Coin3DScreen> createState() => _Coin3DScreenState();
}

class _Coin3DScreenState extends State<Coin3DScreen> {
  late WebViewController _controller;
  String _result = "";
  double _opacity = 1.0;
  bool _isPageReady = false;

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
            _syncPausedState();
          } else if (HapticHelper.tryHandleImpactMessage(
            message.message,
            enabled: widget.isExpanded,
            maxSpeed: 56.0,
            surface: HapticSurface.coin,
          )) {
            return;
          } else {
            // "HEADS" or "TAILS"
            setState(() {
              _result = message.message;
              _opacity = 1.0;
            });
          }
        },
      )
      ..loadFlutterAsset('assets/coin_engine.html');
  }

  @override
  void didUpdateWidget(covariant Coin3DScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showButton != widget.showButton) {
      _syncPausedState();
    }
  }

  void _syncPausedState() {
    if (!_isPageReady) return;
    _controller.runJavaScript('window.setPaused?.(${widget.showButton});');
  }

  void _flipCoin() {
    if (_isPageReady) {
      HapticHelper.prepare(surface: HapticSurface.coin);
      _controller.runJavaScript('throwCoin();');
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
      displayText: widget.isExpanded ? _result : 'COIN',
      collapseIcon: Icons.arrow_drop_up_rounded,
      onTap: _flipCoin,
      viewportHeight: widget.viewportHeight,
    );
  }
}
