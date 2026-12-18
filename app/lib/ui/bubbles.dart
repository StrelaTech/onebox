import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

/// Animated field of floating bubbles used as an ambient page background.
///
/// One [AnimationController] drives a [CustomPainter], so the whole field costs
/// a single repaint per frame and never allocates individual widgets. The tint
/// follows the VPN status: primary when idle, orange while connecting and green
/// when the tunnel is up.
class BubbleField extends StatefulWidget {
  const BubbleField({
    super.key,
    required this.child,
    required this.tint,
    this.active = false,
    this.density = 18,
    this.opacity = 1,
  });

  final Widget child;
  final Color tint;
  final bool active;
  final int density;
  final double opacity;

  @override
  State<BubbleField> createState() => _BubbleFieldState();
}

class _BubbleFieldState extends State<BubbleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 44),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _BubbleFieldPainter(
                    progress: _controller.value,
                    tint: widget.tint,
                    active: widget.active,
                    density: widget.density,
                    opacity: widget.opacity,
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BubbleSpec {
  const _BubbleSpec({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
    required this.wobble,
    required this.alpha,
    required this.ring,
  });

  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;
  final double wobble;
  final double alpha;
  final bool ring;
}

List<_BubbleSpec> _makeBubbles(int density) {
  final random = math.Random(4242 + density);
  return List<_BubbleSpec>.generate(density, (i) {
    final small = random.nextDouble() < 0.65;
    return _BubbleSpec(
      x: random.nextDouble(),
      y: random.nextDouble(),
      radius: small
          ? 4 + random.nextDouble() * 14
          : 16 + random.nextDouble() * 30,
      speed: 0.35 + random.nextDouble() * 1.15,
      phase: random.nextDouble() * math.pi * 2,
      wobble: 0.4 + random.nextDouble() * 1.4,
      alpha: 0.035 + random.nextDouble() * 0.075,
      ring: random.nextDouble() < 0.28,
    );
  });
}

class _BubbleFieldPainter extends CustomPainter {
  _BubbleFieldPainter({
    required this.progress,
    required this.tint,
    required this.active,
    required this.density,
    required this.opacity,
  });

  final double progress;
  final Color tint;
  final bool active;
  final int density;
  final double opacity;

  static final Map<int, List<_BubbleSpec>> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    final bubbles = _cache.putIfAbsent(density, () => _makeBubbles(density));
    final t = progress;
    final boost = active ? 1.35 : 1.0;
    final base = Colors.white;
    for (final b in bubbles) {
      final travel = (b.y - t * b.speed * 1.6) % 1.2;
      final y = (travel - 0.1) * size.height;
      final x =
          (b.x + math.sin(t * math.pi * 2 * b.wobble + b.phase) * 0.045) *
          size.width;
      final pulse =
          0.86 + 0.14 * math.sin(t * math.pi * 2 * b.wobble * 2 + b.phase);
      final radius = b.radius * pulse;
      final alpha = (b.alpha * boost * opacity).clamp(0.0, 1.0);
      final center = Offset(x, y);
      final rect = Rect.fromCircle(center: center, radius: radius);

      if (b.ring) {
        canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = tint.withValues(alpha: alpha * 1.8),
        );
        canvas.drawCircle(
          center,
          radius * 0.72,
          Paint()..color = tint.withValues(alpha: alpha * 0.25),
        );
      } else {
        final shader = RadialGradient(
          colors: [
            base.withValues(alpha: alpha * 0.65),
            tint.withValues(alpha: alpha * 1.4),
            tint.withValues(alpha: alpha * 0.55),
            tint.withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 0.72, 1],
        ).createShader(rect);
        canvas.drawCircle(center, radius, Paint()..shader = shader);
      }

      canvas.drawCircle(
        center + Offset(-radius * 0.32, -radius * 0.34),
        radius * 0.16,
        Paint()..color = base.withValues(alpha: alpha * 1.1),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BubbleFieldPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.tint != tint ||
      oldDelegate.active != active ||
      oldDelegate.density != density ||
      oldDelegate.opacity != opacity;
}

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

/// Floating bottom navigation: every tab is an independent bubble that gently
/// drifts up and down. The active bubble expands into a pill with its label and
/// releases two small satellite bubbles.
class BubbleNavigationBar extends StatefulWidget {
  const BubbleNavigationBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.tint,
  });

  final List<BubbleNavEntry> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color? tint;

  @override
  State<BubbleNavigationBar> createState() => _BubbleNavigationBarState();
}

class _BubbleNavigationBarState extends State<BubbleNavigationBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final tint = widget.tint ?? colors.primary;
    return SizedBox(
      height: 94,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _float,
                  builder: (context, _) => CustomPaint(
                    painter: _NavBubblesPainter(
                      progress: _float.value,
                      tint: tint,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.items.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                AnimatedBuilder(
                  animation: _float,
                  builder: (context, child) {
                    final phase = i * 1.9;
                    final dy =
                        math.sin(_float.value * math.pi * 2 + phase) * 4.2;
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
        ],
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
      duration: const Duration(milliseconds: 380),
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
                duration: const Duration(milliseconds: 260),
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
                  child: SuiIcon(iconName, size: 22, color: contentColor),
                ),
              ),
              Flexible(
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 300),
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
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          bubble,
          Positioned(
            right: -3,
            top: -12,
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 260),
                opacity: selected ? 1 : 0,
                child: _SatelliteBubble(size: 13, color: widget.tint),
              ),
            ),
          ),
          Positioned(
            left: -7,
            bottom: -8,
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 260),
                opacity: selected ? 1 : 0,
                child: _SatelliteBubble(size: 8, color: colors.secondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SatelliteBubble extends StatelessWidget {
  const _SatelliteBubble({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.35),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
    );
  }
}

class _NavBubblesPainter extends CustomPainter {
  _NavBubblesPainter({required this.progress, required this.tint});

  final double progress;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    const specs = <(double, double, double, double)>[
      (0.08, 0.78, 5, 0.0),
      (0.2, 0.28, 3, 1.4),
      (0.47, 0.85, 4, 2.6),
      (0.7, 0.2, 6, 0.8),
      (0.86, 0.72, 3.5, 3.4),
      (0.62, 0.92, 2.5, 4.4),
    ];
    for (final (x, y, radius, phase) in specs) {
      final drift = math.sin(progress * math.pi * 2 + phase) * 7;
      final center = Offset(
        x * size.width + drift,
        (y + math.sin(progress * math.pi * 4 + phase) * 0.08) * size.height,
      );
      final r =
          radius * (0.85 + 0.15 * math.sin(progress * math.pi * 2 + phase));
      canvas.drawCircle(
        center,
        r,
        Paint()..color = tint.withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = tint.withValues(alpha: 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NavBubblesPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.tint != tint;
}
