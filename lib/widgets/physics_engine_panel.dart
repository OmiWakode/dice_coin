import 'package:dice_coin/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Identifies the 3D surface zone so Studio Tabletop colors match its material.
enum StudioZoneKind { dice, coin }

/// Shared helpers for pushing Flutter UI state into the 3D WebView engines.
class PhysicsWebViewBridge {
  static Future<void> syncPaused(
    WebViewController controller, {
    required bool isReady,
    required bool paused,
  }) async {
    if (!isReady) return;
    await controller.runJavaScript('window.setPaused?.($paused);');
  }

  static Future<void> syncTheme(
    WebViewController controller, {
    required bool isReady,
    required Brightness brightness,
  }) async {
    if (!isReady) return;
    final String themeName = brightness == Brightness.light ? 'light' : 'dark';
    await controller.runJavaScript("window.setTheme?.('$themeName');");
  }
}

/// Shared layout for a 3D physics WebView panel with Studio Tabletop backdrop,
/// corner status chip, watermark result text, tap trigger, and themed collapse bar.
class PhysicsEnginePanel extends StatelessWidget {
  final WebViewController controller;
  final bool isExpanded;
  final bool showButton;
  final double opacity;
  final String displayText;
  final IconData collapseIcon;
  final VoidCallback onTap;
  final double? viewportHeight;
  final StudioZoneKind zoneKind;
  final String badgeText;
  final String collapsedLabel;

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
    this.zoneKind = StudioZoneKind.dice,
    this.badgeText = '',
    this.collapsedLabel = '',
  });

  static const Duration _animDuration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final StudioThemeColors studio = StudioThemeColors.of(context);
    final bool isDice = zoneKind == StudioZoneKind.dice;
    final Color stageCenter =
        isDice ? studio.diceStageCenter : studio.coinStageCenter;
    final Color stageEdge = isDice ? studio.diceStageEdge : studio.coinStageEdge;
    final Color watermarkColor =
        isDice ? studio.diceWatermark : studio.coinWatermark;
    final Color badgeBg = isDice ? studio.diceBadgeBg : studio.coinBadgeBg;
    final Color badgeFg = isDice ? studio.diceBadgeText : studio.coinBadgeText;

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

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 0.92,
          colors: [stageCenter, stageEdge],
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: AnimatedOpacity(
                        curve: Curves.easeIn,
                        opacity: opacity,
                        duration: const Duration(milliseconds: 100),
                        child: Text(
                          displayText,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: watermarkColor,
                            letterSpacing: -0.8,
                            fontFamily: 'Manrope',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                webView,
                if (badgeText.isNotEmpty && !showButton)
                  Positioned(
                    top: 12,
                    left: 14,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (isExpanded)
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTap: onTap,
                    ),
                  ),
                if (showButton)
                  Positioned.fill(
                    child: _ThemedCollapseBar(
                      stageEdge: stageEdge,
                      divider: studio.divider,
                      textPrimary: studio.textPrimary,
                      textMuted: studio.textMuted,
                      label: collapsedLabel.isNotEmpty
                          ? collapsedLabel
                          : (isDice ? 'Dice Arena' : 'Coin Arena'),
                      collapseIcon: collapseIcon,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemedCollapseBar extends StatelessWidget {
  final Color stageEdge;
  final Color divider;
  final Color textPrimary;
  final Color textMuted;
  final String label;
  final IconData collapseIcon;

  const _ThemedCollapseBar({
    required this.stageEdge,
    required this.divider,
    required this.textPrimary,
    required this.textMuted,
    required this.label,
    required this.collapseIcon,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: stageEdge,
        border: Border(
          top: BorderSide(color: divider, width: 1),
          bottom: BorderSide(color: divider, width: 1),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textPrimary,
                ),
              ),
            ),
            Text(
              'Tap to split',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: textMuted,
              ),
            ),
            const SizedBox(width: 4),
            Icon(collapseIcon, size: 24, color: textPrimary),
          ],
        ),
      ),
    );
  }
}
