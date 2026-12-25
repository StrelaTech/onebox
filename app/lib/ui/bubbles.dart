import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import 'motion.dart';

/// One tab in the floating [BubbleNavigationBar].
class BubbleNavEntry {
  const BubbleNavEntry({
    required this.icon,
    this.selectedIcon,
    required this.label,
  });

  final String icon;
  final String? selectedIcon;
  final String label;
}

/// Floating bottom navigation: three independent bubbles that gently drift
/// up and down. The active bubble expands into a pill with its label.
class BubbleNavigationBar extends StatefulWidget {
  const BubbleNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.tint,
    this.simplified = false,
  });

  final List<BubbleNavEntry> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color? tint;
  final bool simplified;

  @override
  State<BubbleNavigationBar> createState() => _BubbleNavigationBarState();
}

class _BubbleNavigationBarState extends State<BubbleNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void initState() {
    super.initState();
    _syncFloat();
  }

  @override
  void didUpdateWidget(covariant BubbleNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncFloat();
  }

  void _syncFloat() {
    if (Motion.enabled) {
      if (!_float.isAnimating) _float.repeat(reverse: true);
    } else {
      _float.stop();
      _float.value = 0;
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    if (widget.simplified) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: colors.dividerLine.withValues(alpha: 0.85),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              for (var i = 0; i < widget.items.length; i++)
                Expanded(
                  child: _SimplifiedNavTab(
                    entry: widget.items[i],
                    selected: i == widget.selectedIndex,
                    onTap: () => widget.onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    final tint = widget.tint ?? colors.primary;
    return SizedBox(
      height: 94,
      child: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < widget.items.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              AnimatedBuilder(
                animation: _float,
                builder: (context, child) {
                  final phase = i * 1.9;
                  final dy = Motion.enabled
                      ? math.sin(_float.value * math.pi * 2 + phase) * 4.2
                      : 0.0;
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: child,
                  );
                },
                child: _BubbleNavButton(
                  entry: widget.items[i],
                  selected: i == widget.selectedIndex,
                  tint: tint,
                  onTap: () => widget.onSelected(i),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SimplifiedNavTab extends StatelessWidget {
  const _SimplifiedNavTab({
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
    return Padding(
      padding: const EdgeInsets.all(4),
      child: AnimatedContainer(
        duration: Motion.of(const Duration(milliseconds: 200)),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: selected ? colors.primaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SuiIcon(
                  selected ? (entry.selectedIcon ?? entry.icon) : entry.icon,
                  size: 21,
                  color: foreground,
                  filled: selected,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.suiTheme.textStyles.footnote1.copyWith(
                      color: foreground,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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

class _BubbleNavButton extends StatefulWidget {
  const _BubbleNavButton({
    required this.entry,
    required this.selected,
    required this.tint,
    required this.onTap,
  });

  final BubbleNavEntry entry;
  final bool selected;
  final Color tint;
  final VoidCallback onTap;

  @override
  State<_BubbleNavButton> createState() => _BubbleNavButtonState();
}

class _BubbleNavButtonState extends State<_BubbleNavButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  void _handleTap() {
    _tap.forward(from: 0);
    widget.onTap();
  }

  double _tapScale() {
    if (!Motion.enabled) return 1;
    final t = _tap.value;
    if (t <= 0) return 1;
    if (t < 0.3) {
      return 1 - 0.14 * Curves.easeOut.transform(t / 0.3);
    }
    if (t < 0.68) {
      return 0.86 + 0.22 * Curves.easeOut.transform((t - 0.3) / 0.38);
    }
    return 1.08 - 0.08 * Curves.easeInOut.transform((t - 0.68) / 0.32);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final selected = widget.selected;
    final contentColor = selected
        ? colors.onPrimary
        : colors.onBackgroundVariant;
    final iconName = selected
        ? (widget.entry.selectedIcon ?? widget.entry.icon)
        : widget.entry.icon;

    final bubble = AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 380)),
      curve: Curves.easeOutCubic,
      width: selected ? 138 : 56,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: selected
            ? null
            : colors.surfaceContainerHigh.withValues(alpha: 0.9),
        gradient: selected
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  widget.tint,
                  Color.lerp(widget.tint, colors.secondary, 0.55) ??
                      widget.tint,
                ],
              )
            : null,
        border: Border.all(
          color: selected
              ? Colors.white.withValues(alpha: 0.22)
              : colors.dividerLine.withValues(alpha: 0.85),
        ),
        boxShadow: [
          BoxShadow(
            color: (selected ? widget.tint : Colors.black).withValues(
              alpha: selected ? 0.38 : 0.2,
            ),
            blurRadius: selected ? 26 : 14,
            spreadRadius: selected ? 1 : 0,
            offset: Offset(0, selected ? 10 : 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _handleTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: Motion.of(const Duration(milliseconds: 260)),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutBack,
                  ),
                  child: child,
                ),
                child: SizedBox(
                  key: ValueKey(selected),
                  width: 24,
                  height: 24,
                  child: SuiIcon(
                    iconName,
                    size: 22,
                    color: contentColor,
                    filled: selected,
                  ),
                ),
              ),
              Flexible(
                child: AnimatedSize(
                  duration: Motion.of(const Duration(milliseconds: 300)),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.centerLeft,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8, right: 4),
                          child: Text(
                            widget.entry.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.suiTheme.textStyles.footnote1
                                .copyWith(
                                  color: contentColor,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _tap,
      builder: (context, child) =>
          Transform.scale(scale: _tapScale(), child: child),
      child: bubble,
    );
  }
}
