import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import 'bubbles.dart';
import 'motion.dart';

/// Desktop navigation: a vertical menu bar on the left that can collapse into
/// a compact icon rail.
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.collapsed = false,
    this.onToggle,
    this.toggleTooltip = '',
  });

  final List<BubbleNavEntry> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool collapsed;
  final VoidCallback? onToggle;
  final String toggleTooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final width = collapsed ? 78.0 : 240.0;

    final logo = SuiIconTile(
      icon: SuiIcon(SuiIcons.shield, size: 21, color: colors.primary),
      tint: colors.primary,
      background: colors.primaryContainer,
      size: 40,
      iconSize: 21,
      corner: 13,
    );

    final toggle = onToggle == null
        ? null
        : Tooltip(
            message: toggleTooltip,
            waitDuration: const Duration(milliseconds: 350),
            child: SizedBox(
              width: 36,
              height: 36,
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onToggle,
                  customBorder: const CircleBorder(),
                  child: Center(
                    child: AnimatedRotation(
                      turns: collapsed ? 0.5 : 0.0,
                      duration: Motion.of(const Duration(milliseconds: 260)),
                      curve: Curves.easeOutCubic,
                      child: SuiIcon(
                        SuiIcons.arrowLeft,
                        size: 18,
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );

    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        collapsed ? 12 : 20,
        18,
        collapsed ? 12 : 14,
        8,
      ),
      child: collapsed
          ? Column(
              children: [
                logo,
                if (toggle != null) ...[const SizedBox(height: 8), toggle],
              ],
            )
          : Row(
              children: [
                logo,
                const SizedBox(width: 11),
                Expanded(
                  child: AnimatedOpacity(
                    opacity: collapsed ? 0 : 1,
                    duration: Motion.of(const Duration(milliseconds: 180)),
                    child: Text(
                      'OneBox',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: context.suiTheme.textStyles.headline1.copyWith(
                        color: colors.onBackground,
                      ),
                    ),
                  ),
                ),
                ?toggle,
              ],
            ),
    );

    final panel = AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 280)),
      curve: Curves.easeOutCubic,
      width: width,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        border: Border(right: BorderSide(color: colors.dividerLine)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            Expanded(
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
                        collapsed: collapsed,
                        onTap: () => onSelected(i),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return panel;
  }
}

class _SidebarNavItem extends StatefulWidget {
  const _SidebarNavItem({
    required this.entry,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  final BubbleNavEntry entry;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<_SidebarNavItem> createState() => _SidebarNavItemState();
}

class _SidebarNavItemState extends State<_SidebarNavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final selected = widget.selected;
    final foreground = selected
        ? colors.onPrimaryContainer
        : _hovered
        ? colors.onSurfaceContainer
        : colors.onSurfaceContainerVariant;

    Widget item = AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 200)),
      curve: Curves.easeOutCubic,
      height: 52,
      decoration: BoxDecoration(
        color: selected
            ? colors.primaryContainer
            : _hovered
            ? colors.surfaceContainerHigh
            : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected
              ? colors.primary.withValues(alpha: 0.28)
              : Colors.transparent,
        ),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: colors.primary.withValues(alpha: 0.16),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (value) {
            if (_hovered != value) setState(() => _hovered = value);
          },
          child: Row(
            children: [
              const SizedBox(width: 16),
              AnimatedScale(
                scale: (selected || _hovered) ? 1.1 : 1.0,
                duration: Motion.of(const Duration(milliseconds: 180)),
                curve: Curves.easeOutCubic,
                child: SuiIcon(
                  selected
                      ? (widget.entry.selectedIcon ?? widget.entry.icon)
                      : widget.entry.icon,
                  size: 21,
                  color: foreground,
                  filled: selected,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AnimatedOpacity(
                  opacity: widget.collapsed ? 0 : 1,
                  duration: Motion.of(const Duration(milliseconds: 180)),
                  child: Text(
                    widget.entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.suiTheme.textStyles.headline2.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.collapsed) {
      item = Tooltip(
        message: widget.entry.label,
        waitDuration: const Duration(milliseconds: 350),
        child: item,
      );
    }
    return item;
  }
}
