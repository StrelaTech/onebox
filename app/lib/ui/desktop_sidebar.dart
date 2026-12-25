import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../theme.dart';
import 'bubbles.dart';
import 'motion.dart';
import 'status.dart';

/// Desktop navigation: a vertical bar on the left.
///
/// The upper half holds the selected tab menu, the lower half is a large
/// connect/disconnect button.
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.app,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final AppState app;
  final List<BubbleNavEntry> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = app.s;
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border(right: BorderSide(color: colors.dividerLine)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
              child: Row(
                children: [
                  SuiIconTile(
                    icon: SuiIcon(
                      SuiIcons.shield,
                      size: 21,
                      color: colors.primary,
                    ),
                    tint: colors.primary,
                    background: colors.primaryContainer,
                    size: 40,
                    iconSize: 21,
                    corner: 13,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'OneBox',
                      style: context.suiTheme.textStyles.headline1.copyWith(
                        color: colors.onBackground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 1,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _SidebarNavItem(
                        entry: items[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SuiHorizontalDivider(color: colors.dividerLine),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: _SidebarConnectButton(app: app, label: s.connect),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final BubbleNavEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final foreground = selected
        ? colors.onPrimaryContainer
        : colors.onSurfaceContainerVariant;
    return AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 200)),
      curve: Curves.easeOutCubic,
      height: 52,
      decoration: BoxDecoration(
        color: selected ? colors.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Row(
            children: [
              const SizedBox(width: 16),
              SuiIcon(
                selected ? (entry.selectedIcon ?? entry.icon) : entry.icon,
                size: 21,
                color: foreground,
                filled: selected,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.headline2.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarConnectButton extends StatelessWidget {
  const _SidebarConnectButton({required this.app, required this.label});

  final AppState app;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = app.s;
    final status = app.status;
    final Color fill;
    if (status.running) {
      fill = runningColor;
    } else if (status.starting) {
      fill = startingColor;
    } else if (status.error) {
      fill = colors.error;
    } else {
      fill = colors.primary;
    }
    final foreground = _readableForeground(
      fill,
      status.stopped ? colors.onPrimary : Colors.white,
    );
    final active = status.running || status.starting;
    final buttonLabel = status.running
        ? s.disconnect
        : status.starting
        ? s.starting
        : status.error
        ? s.retry
        : label;
    final icon = status.starting
        ? null
        : (status.running ? SuiIcons.pause : SuiIcons.play);

    return AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 280)),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: fill.withValues(alpha: active ? 0.32 : 0.16),
            blurRadius: active ? 26 : 16,
            spreadRadius: active ? 1 : 0,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: status.starting
              ? null
              : () {
                  if (status.running) {
                    app.disconnect();
                  } else {
                    app.connect();
                  }
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: foreground.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: status.starting
                      ? SuiCircularProgressIndicator(
                          size: 26,
                          strokeWidth: 2.5,
                          fillColor: foreground,
                          trackColor: Colors.transparent,
                        )
                      : SuiIcon(
                          icon!,
                          size: 28,
                          color: foreground,
                          filled: status.running,
                        ),
                ),
                const SizedBox(height: 14),
                Text(
                  buttonLabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.headline1.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: Text(
                    statusDescription(status, s),
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: context.suiTheme.textStyles.footnote2.copyWith(
                      color: foreground.withValues(alpha: 0.8),
                    ),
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

Color _readableForeground(Color background, Color preferred) {
  final bg = background.computeLuminance();
  final fg = preferred.computeLuminance();
  final hi = bg > fg ? bg : fg;
  final lo = bg > fg ? fg : bg;
  final contrast = (hi + 0.05) / (lo + 0.05);
  if (contrast >= 3.0) return preferred;
  return bg > 0.5 ? Colors.black : Colors.white;
}
