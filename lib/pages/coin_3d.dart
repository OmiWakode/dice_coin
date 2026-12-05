import 'package:dice_coin/helpers/haptic_helper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Coin3DScreen extends StatefulWidget {
  final bool isExpanded;
  final bool showButton;

  const Coin3DScreen({
    super.key,
    required this.isExpanded,
    required this.showButton,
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
          } else if (HapticHelper.tryHandleImpactMessage(
            message.message,
            enabled: widget.isExpanded,
            maxSpeed: 28.0,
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
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              SizedBox(
                width: double.infinity,
                height: double.infinity,
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: AnimatedOpacity(
                    curve: Curves.easeIn,
                    opacity: _opacity,
                    duration: const Duration(milliseconds: 100),
                    child: Text(
                      widget.isExpanded ? _result : 'COIN',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.white12,
                        letterSpacing: -0.8,
                        fontFamily: 'Manrope',
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: WebViewWidget(controller: _controller),
              ),
              if (widget.isExpanded)
                Positioned.fill(
                    child: GestureDetector(
                  onTap: _flipCoin,
                )),
              if (widget.showButton)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Container(
                        color: Colors.black,
                        child: Container(
                          height: MediaQuery.of(context).size.height / 12,
                          color: Colors.white24,
                          child: Icon(
                            Icons.arrow_drop_up_rounded,
                            size: 72,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
