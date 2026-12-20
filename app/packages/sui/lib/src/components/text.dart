import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Text on the SUI type scale. Colour defaults to the surrounding content
/// colour, which containers such as [SuiSurface] and [SuiButton] override.
class SuiText extends StatelessWidget {
  const SuiText(
    this.text, {
    super.key,
    this.style,
    this.color,
    this.maxLines,
    this.overflow,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;
  final Color? color;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final resolved = (style ?? theme.textStyles.body1).copyWith(
      color: color ?? DefaultTextStyle.of(context).style.color,
    );
    return Text(
      text,
      style: resolved,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}

/// Thin divider line.
class SuiHorizontalDivider extends StatelessWidget {
  const SuiHorizontalDivider({super.key, this.color, this.thickness = 1});

  final Color? color;
  final double thickness;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: thickness,
      width: double.infinity,
      color: color ?? context.suiColors.dividerLine,
    );
  }
}
