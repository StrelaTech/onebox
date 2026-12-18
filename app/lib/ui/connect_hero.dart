import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../theme.dart';
import 'status.dart';

class ConnectHero extends StatelessWidget {
  const ConnectHero({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final status = app.status;
    final tint = statusColor(status.state);
    final colors = context.suiColors;
    return SuiCard(
      color: colors.surfaceContainer.withValues(alpha: 0.78),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1).animate(animation),
                child: child,
              ),
            ),
            child: Row(
              key: ValueKey('title-${status.state}'),
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: tint,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  statusTitle(status, s),
                  style: context.suiTheme.textStyles.footnote1.copyWith(
                    color: tint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _BigConnectButton(app: app),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: child,
              ),
            ),
            child: Text(
              statusDescription(status, s),
              key: ValueKey('desc-${status.state}'),
              textAlign: TextAlign.center,
              style: context.suiTheme.textStyles.body2.copyWith(
                color: colors.onSurfaceContainerVariant,
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: status.running
                ? Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: _ConnectionStats(app: app),
                  )
                : const SizedBox(width: double.infinity),
          ),
          if (status.error) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: SuiIcon(
                      SuiIcons.alert,
                      size: 14,
                      color: colors.error,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status.message,
                      style: context.suiTheme.textStyles.footnote2.copyWith(
                        fontFamily: 'monospace',
                        color: colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BigConnectButton extends StatefulWidget {
  const _BigConnectButton({required this.app});
  final AppState app;

  @override
  State<_BigConnectButton> createState() => _BigConnectButtonState();
}

class _BigConnectButtonState extends State<_BigConnectButton>
    with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );
  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant _BigConnectButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasRunning = oldWidget.app.status.running;
    _syncPulse();
    if (!wasRunning && widget.app.status.running) {
      _burst.forward(from: 0);
    }
  }

  void _syncPulse() {
    final status = widget.app.status;
    if (status.running || status.starting) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _orbit.dispose();
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    final status = widget.app.status;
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
    final contentColor = status.stopped ? colors.onPrimary : Colors.white;
    final label = status.running
        ? s.disconnect
        : status.starting
        ? s.starting
        : status.error
        ? s.retry
        : s.connect;
    final active = status.running || status.starting;

    return SizedBox(
      width: 280,
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (active)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _orbit,
                builder: (context, _) => CustomPaint(
                  size: const Size.square(280),
                  painter: _OrbitBubblesPainter(
                    progress: _orbit.value,
                    color: fill,
                    starting: status.starting,
                  ),
                ),
              ),
            ),
          if (active)
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final p = _pulse.value;
                return Container(
                  width: 216 + 36 * p,
                  height: 216 + 36 * p,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 2,
                      color: fill.withValues(alpha: (1 - p) * 0.35),
                    ),
                  ),
                );
              },
            ),
          AnimatedBuilder(
            animation: _burst,
            builder: (context, child) {
              final t = _burst.value;
              if (t <= 0 || t >= 1) return child!;
              final eased = Curves.easeOutCubic.transform(t);
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  child!,
                  Container(
                    width: 216 + 76 * eased,
                    height: 216 + 76 * eased,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        width: 3 * (1 - eased) + 0.5,
                        color: fill.withValues(alpha: (1 - eased) * 0.7),
                      ),
                    ),
                  ),
                ],
              );
            },
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final scale = active
                    ? 1 + 0.012 * math.sin(_pulse.value * math.pi * 2)
                    : 1.0;
                return Transform.scale(scale: scale, child: child);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                width: 216,
                height: 216,
                decoration: BoxDecoration(
                  color: fill,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: fill.withValues(alpha: active ? 0.42 : 0.22),
                      blurRadius: active ? 34 : 22,
                      spreadRadius: active ? 2 : 0,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: status.starting
                        ? null
                        : () {
                            if (status.running) {
                              widget.app.disconnect();
                            } else {
                              widget.app.connect();
                            }
                          },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(
                                scale: CurvedAnimation(
                                  parent: animation,
                                  curve: Curves.easeOutBack,
                                ),
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              ),
                          child: status.starting
                              ? SuiCircularProgressIndicator(
                                  key: const ValueKey('starting'),
                                  size: 38,
                                  strokeWidth: 3,
                                  fillColor: contentColor,
                                  trackColor: Colors.transparent,
                                )
                              : SuiIcon(
                                  status.running
                                      ? SuiIcons.pause
                                      : SuiIcons.play,
                                  key: ValueKey(status.running),
                                  size: 38,
                                  color: contentColor,
                                ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          label,
                          style: context.suiTheme.textStyles.headline2.copyWith(
                            color: contentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dotted orbit ring and small bubbles circling the big connect button.
class _OrbitBubblesPainter extends CustomPainter {
  _OrbitBubblesPainter({
    required this.progress,
    required this.color,
    required this.starting,
  });

  final double progress;
  final Color color;
  final bool starting;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final ringRadius = size.shortestSide / 2 - 12;
    final angle = progress * math.pi * 2;

    // Dotted orbit ring.
    const dots = 40;
    for (var i = 0; i < dots; i++) {
      final a = angle + i * math.pi * 2 / dots;
      final fade = 0.12 + 0.22 * (0.5 + 0.5 * math.sin(a * 2 + angle));
      final p = center + Offset(math.cos(a), math.sin(a)) * ringRadius;
      canvas.drawCircle(p, 1.3, Paint()..color = color.withValues(alpha: fade));
    }

    // Orbiting bubbles at different radii, sizes and directions.
    const specs = <(double, double, double, double)>[
      (0.0, 6.0, 10.0, 1.0),
      (2.1, -6.0, 6.5, -1.0),
      (4.2, 3.0, 8.0, 1.0),
      (5.3, -2.0, 4.5, -1.0),
    ];
    for (final (phase, radiusDelta, bubbleRadius, direction) in specs) {
      final a = angle * direction + phase;
      final r = ringRadius + radiusDelta;
      final pos = center + Offset(math.cos(a), math.sin(a)) * r;
      final pulse = 0.86 + 0.14 * math.sin(angle * 2 + phase);
      final br = bubbleRadius * pulse;
      final rect = Rect.fromCircle(center: pos, radius: br);
      final shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.55),
          color.withValues(alpha: starting ? 0.5 : 0.65),
          color.withValues(alpha: 0.15),
        ],
        stops: const [0, 0.5, 1],
      ).createShader(rect);
      canvas.drawCircle(pos, br, Paint()..shader = shader);
      canvas.drawCircle(
        pos + Offset(-br * 0.3, -br * 0.32),
        br * 0.2,
        Paint()..color = Colors.white.withValues(alpha: 0.75),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitBubblesPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.starting != starting;
}

class _ConnectionStats extends StatefulWidget {
  const _ConnectionStats({required this.app});
  final AppState app;

  @override
  State<_ConnectionStats> createState() => _ConnectionStatsState();
}

class _ConnectionStatsState extends State<_ConnectionStats> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int millis) {
    final totalSeconds = millis ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:${two(minutes)}:${two(seconds)}';
    return '${two(minutes)}:${two(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    final since = widget.app.connectedSince;
    final elapsed = since == null
        ? 0
        : DateTime.now().difference(since).inMilliseconds.clamp(0, 1 << 62);
    final traffic = widget.app.traffic;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          _StatItem(
            icon: SuiIcons.timer,
            label: s.connectionTimeLabel,
            value: _formatDuration(elapsed),
            tint: colors.primary,
          ),
          _StatItem(
            icon: SuiIcons.upload,
            label: s.trafficSentLabel,
            value: s.formatBytes(traffic.tx),
            tint: colors.primary,
          ),
          _StatItem(
            icon: SuiIcons.download,
            label: s.trafficReceivedLabel,
            value: s.formatBytes(traffic.rx),
            tint: colors.primary,
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
  });
  final String icon;
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SuiIcon(icon, size: 13, color: tint),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.footnote2.copyWith(
                    color: colors.onSurfaceContainerVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            style: context.suiTheme.textStyles.footnote1.copyWith(
              color: colors.onSurfaceContainer,
            ),
          ),
        ],
      ),
    );
  }
}
