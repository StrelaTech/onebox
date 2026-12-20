import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Indeterminate circular progress indicator drawn on a [CustomPaint].
class SuiCircularProgressIndicator extends StatefulWidget {
  const SuiCircularProgressIndicator({
    super.key,
    this.size = 32,
    this.fillColor,
    this.trackColor,
    this.strokeWidth = 3,
  });

  final double size;
  final Color? fillColor;
  final Color? trackColor;
  final double strokeWidth;

  @override
  State<SuiCircularProgressIndicator> createState() =>
      _SuiCircularProgressIndicatorState();
}

class _SuiCircularProgressIndicatorState
    extends State<SuiCircularProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disabled) {
      _controller.stop();
      _controller.value = 0.25;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final fill = widget.fillColor ?? colors.primary;
    final track = widget.trackColor;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _CircularPainter(
            angle: _controller.value * 2 * math.pi,
            fillColor: fill,
            trackColor: track ?? Colors.transparent,
            strokeWidth: widget.strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _CircularPainter extends CustomPainter {
  const _CircularPainter({
    required this.angle,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double angle;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (trackColor != Colors.transparent) {
      canvas.drawArc(
        rect.deflate(strokeWidth / 2),
        0,
        2 * math.pi,
        false,
        stroke..color = trackColor,
      );
    }
    canvas.drawArc(
      rect.deflate(strokeWidth / 2),
      angle,
      1.5 * math.pi,
      false,
      stroke..color = fillColor,
    );
  }

  @override
  bool shouldRepaint(_CircularPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.fillColor != fillColor ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Determinate linear progress bar with a rounded track and fill.
class SuiLinearProgressIndicator extends StatelessWidget {
  const SuiLinearProgressIndicator({
    super.key,
    required this.value,
    this.height = 4,
    this.fillColor,
    this.trackColor,
  });

  /// Progress in the 0..1 range.
  final double value;
  final double height;
  final Color? fillColor;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final radius = BorderRadius.circular(height / 2);

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: trackColor ?? colors.surfaceContainerHigh,
              ),
            ),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0, 1).toDouble(),
              child: ColoredBox(color: fillColor ?? colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Indeterminate linear progress indicator: a sliding segment.
class SuiInfiniteProgressIndicator extends StatefulWidget {
  const SuiInfiniteProgressIndicator({super.key, this.height = 3, this.color});

  final double height;
  final Color? color;

  @override
  State<SuiInfiniteProgressIndicator> createState() =>
      _SuiInfiniteProgressIndicatorState();
}

class _SuiInfiniteProgressIndicatorState
    extends State<SuiInfiniteProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disabled) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fill = widget.color ?? context.suiColors.primary;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _SlidePainter(
              progress: _controller.value * 2 - 1,
              color: fill,
            ),
          ),
        ),
      ),
    );
  }
}

class _SlidePainter extends CustomPainter {
  const _SlidePainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width * 0.33;
    final travel = size.width + barWidth;
    final x = travel * (progress + 1) / 2 - barWidth;
    final paint = Paint()..color = color;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 0, barWidth, size.height),
        Radius.circular(size.height / 2),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_SlidePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
