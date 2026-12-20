import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens/tokens.dart';

/// Rounded container with a token-styled fill, optional border and tap.
/// Mirrors the Compose `Surface`: children inherit a matching content colour.
class SuiSurface extends StatelessWidget {
  const SuiSurface({
    super.key,
    required this.child,
    this.color,
    this.borderRadius,
    this.border,
    this.padding,
    this.onTap,
  });

  final Widget child;
  final Color? color;
  final BorderRadiusGeometry? borderRadius;
  final BoxBorder? border;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final fill = color ?? colors.surfaceContainer;
    final contentColor = colors.contentColorFor(fill) ?? colors.onBackground;
    final radius = borderRadius ?? BorderRadius.circular(SuiTokens.radius.lg);
    final inkRadius = radius is BorderRadius ? radius : BorderRadius.zero;

    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    if (border != null) {
      content = DecoratedBox(
        decoration: BoxDecoration(border: border, borderRadius: radius),
        child: content,
      );
    }
    if (onTap != null) {
      content = InkWell(onTap: onTap, borderRadius: inkRadius, child: content);
    }

    return DefaultTextStyle.merge(
      style: TextStyle(color: contentColor),
      child: IconTheme.merge(
        data: IconThemeData(color: contentColor),
        child: Material(
          color: fill,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: content,
        ),
      ),
    );
  }
}
