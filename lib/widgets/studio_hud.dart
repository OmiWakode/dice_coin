import 'package:dice_coin/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// A single settled roll or flip entry displayed in [StudioHud].
@immutable
class RollHistoryEntry {
  final String label;
  final bool isDice;

  const RollHistoryEntry({
    required this.label,
    required this.isDice,
  });

  /// Formats raw physics engine results into compact badge chips.
  factory RollHistoryEntry.fromEngineResult(String raw, {required bool isDice}) {
    if (isDice) {
      return RollHistoryEntry(label: raw, isDice: true);
    }
    final String shortCoin = switch (raw.toUpperCase()) {
      'HEADS' => 'H',
      'TAILS' => 'T',
      'EDGE' => 'E',
      _ => raw.isNotEmpty ? raw[0].toUpperCase() : '?',
    };
    return RollHistoryEntry(label: shortCoin, isDice: false);
  }
}

/// Top utility strip for Direction B ("Studio Tabletop") showing recent
/// outcomes, collision haptics toggle, and the 3-state theme mode button.
class StudioHud extends StatelessWidget {
  final List<RollHistoryEntry> history;
  final bool hapticsEnabled;
  final AppThemePreference themePreference;
  final VoidCallback onToggleHaptics;
  final VoidCallback onCycleTheme;

  const StudioHud({
    super.key,
    required this.history,
    required this.hapticsEnabled,
    required this.themePreference,
    required this.onToggleHaptics,
    required this.onCycleTheme,
  });

  @override
  Widget build(BuildContext context) {
    final StudioThemeColors studio = StudioThemeColors.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: studio.hudBg,
        border: Border(
          bottom: BorderSide(color: studio.divider, width: 1),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _HistoryTrail(history: history, studio: studio),
          ),
          const SizedBox(width: 8),
          _HudPillButton(
            key: const Key('haptics-toggle-button'),
            semanticsLabel: hapticsEnabled
                ? 'Haptics enabled, tap to mute'
                : 'Haptics muted, tap to enable',
            icon: hapticsEnabled
                ? Icons.vibration_rounded
                : Icons.do_not_disturb_on_rounded,
            label: hapticsEnabled ? 'Haptics' : 'Muted',
            studio: studio,
            isMuted: !hapticsEnabled,
            onTap: onToggleHaptics,
          ),
          const SizedBox(width: 6),
          _HudPillButton(
            key: const Key('theme-cycle-button'),
            semanticsLabel: themePreference.semanticsLabel,
            icon: themePreference.icon,
            label: themePreference.shortLabel,
            studio: studio,
            onTap: onCycleTheme,
          ),
        ],
      ),
    );
  }
}

class _HistoryTrail extends StatelessWidget {
  final List<RollHistoryEntry> history;
  final StudioThemeColors studio;

  const _HistoryTrail({
    required this.history,
    required this.studio,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Recent',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: studio.textMuted,
          ),
        ),
        const SizedBox(width: 8),
        if (history.isEmpty)
          Text(
            'Ready',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: studio.textMuted,
            ),
          )
        else
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = 0; i < history.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    _HistoryChip(
                      entry: history[i],
                      isLatest: i == 0,
                      studio: studio,
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _HistoryChip extends StatelessWidget {
  final RollHistoryEntry entry;
  final bool isLatest;
  final StudioThemeColors studio;

  const _HistoryChip({
    required this.entry,
    required this.isLatest,
    required this.studio,
  });

  @override
  Widget build(BuildContext context) {
    final Color bgColor = isLatest
        ? (entry.isDice ? studio.diceBadgeBg : studio.coinBadgeBg)
        : Colors.transparent;
    final Color textColor = isLatest
        ? (entry.isDice ? studio.diceBadgeText : studio.coinBadgeText)
        : studio.textMuted;
    final Color borderColor = isLatest ? studio.pillBorder : studio.divider;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Text(
        entry.label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: textColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _HudPillButton extends StatelessWidget {
  final String semanticsLabel;
  final IconData icon;
  final String label;
  final StudioThemeColors studio;
  final bool isMuted;
  final VoidCallback onTap;

  const _HudPillButton({
    super.key,
    required this.semanticsLabel,
    required this.icon,
    required this.label,
    required this.studio,
    this.isMuted = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color fgColor = isMuted ? studio.textMuted : studio.textPrimary;

    return Semantics(
      button: true,
      label: semanticsLabel,
      child: Material(
        color: studio.pillBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: studio.pillBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fgColor),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
