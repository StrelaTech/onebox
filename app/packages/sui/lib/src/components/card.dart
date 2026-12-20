import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens/tokens.dart';

/// Card: rounded surface with inner padding.
class SuiCard extends StatelessWidget {
  const SuiCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final fill = color ?? colors.surfaceContainer;
    final contentColor = colors.contentColorFor(fill) ?? colors.onBackground;

    return DefaultTextStyle.merge(
      style: TextStyle(color: contentColor),
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius:
              borderRadius ?? BorderRadius.circular(SuiTokens.radius.lg),
        ),
        padding: padding,
        child: child,
      ),
    );
  }
}
