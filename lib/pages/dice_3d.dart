import 'dart:convert'; // For base64Encode
import 'package:dice_coin/helpers/haptic_helper.dart';
import 'package:flutter/services.dart'; // For rootBundle
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class RealPhysicsDiceScreen extends StatefulWidget {
  final bool isExpanded;
  final bool showButton;

  const RealPhysicsDiceScreen({
    super.key,
    required this.isExpanded,
    required this.showButton,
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
          },
        ),
      );
  }

  // Reads the binary GLB file and sends it to JS as a string
  Future<void> _injectDiceModel() async {
    try {
      final ByteData data = await rootBundle.load('assets/dice.glb');
      final Uint8List bytes = data.buffer.asUint8List();
      final String base64String = base64Encode(bytes);

      // Call the JS function defined in the HTML
      _controller.runJavaScript("window.loadDiceFromBase64('$base64String');");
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
                        widget.isExpanded ? _result : 'DICE',
                        style: TextStyle(
                          letterSpacing: -0.8,
                          fontWeight: FontWeight.w800,
                          color: Colors.white12,
                          fontFamily: 'Manrope',
                        ),
                      ),
                    ),
                  ),
                ),
                WebViewWidget(controller: _controller),
                if (widget.isExpanded)
                  Positioned.fill(
                    // ✅ Replaced Expanded with Positioned.fill
                    child: GestureDetector(
                      behavior: HitTestBehavior
                          .translucent, // ✅ Ensures taps register even on transparent parts
                      onTap: _throwDice,
                    ),
                  ),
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
                              Icons.arrow_drop_down_rounded,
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
