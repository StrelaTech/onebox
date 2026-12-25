import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import 'bubbles.dart';
import 'motion.dart';

/// Desktop navigation: a vertical menu bar on the left.
class DesktopSidebar extends StatelessWidget {
  const DesktopSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<BubbleNavEntry> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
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
