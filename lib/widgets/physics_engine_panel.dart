import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Shared layout for a 3D physics WebView panel with result backdrop, tap
/// trigger, collapse bar, and stable viewport sizing during expand animations.
class PhysicsEnginePanel extends StatelessWidget {
  final WebViewController controller;
  final bool isExpanded;
  final bool showButton;
  final double opacity;
  final String displayText;
  final IconData collapseIcon;
  final VoidCallback onTap;
  final double? viewportHeight;

  const PhysicsEnginePanel({
    super.key,
    required this.controller,
    required this.isExpanded,
    required this.showButton,
    required this.opacity,
    required this.displayText,
    required this.collapseIcon,
    required this.onTap,
    this.viewportHeight,
  });

  static const Duration _animDuration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final Widget webViewWidget = WebViewWidget(controller: controller);
    final Widget webView = (viewportHeight != null && viewportHeight! > 0)
        // Keep the PlatformView at a constant expanded height so expand/collapse
        // transitions scale on the GPU instead of reallocating WebGL/ImageReader
        // buffers on every animation frame.
        ? AnimatedScale(
            scale: isExpanded ? 1.0 : 0.62,
            duration: _animDuration,
            curve: Curves.easeInOut,
            child: OverflowBox(
              minHeight: viewportHeight,
              maxHeight: viewportHeight,
              alignment: Alignment.center,
              child: SizedBox(
                width: double.infinity,
                height: viewportHeight,
                child: webViewWidget,
              ),
            ),
          )
        : SizedBox(width: double.infinity, child: webViewWidget);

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
                    opacity: opacity,
                    duration: const Duration(milliseconds: 100),
                    child: Text(
                      displayText,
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
              webView,
              if (isExpanded)
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: onTap,
                  ),
                ),
              if (showButton)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: double.infinity,
                        height: MediaQuery.sizeOf(context).height / 12,
                        child: ColoredBox(
                          color: Colors.white24,
                          child: Icon(collapseIcon, size: 72),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
