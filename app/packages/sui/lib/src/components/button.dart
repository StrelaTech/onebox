import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens/tokens.dart';

/// Pill button that mirrors the Compose `Button` and React `Button`.
enum SuiButtonVariant { primary, secondary }

class SuiButton extends StatelessWidget {
  const SuiButton({
    super.key,
    required this.onPressed,
    this.variant = SuiButtonVariant.primary,
    this.label,
    this.child,
    this.leading,
    this.trailing,
  }) : assert(
          label != null || child != null,
          'SuiButton needs either a label or a child.',
        );

  final VoidCallback? onPressed;
  final SuiButtonVariant variant;

  /// Convenience text content rendered with the `button` text style.
  final String? label;

  /// Custom content; takes precedence over [label].
  final Widget? child;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;
    final enabled = onPressed != null;

    var (background, foreground) = switch (variant) {
      SuiButtonVariant.primary when enabled => (
          colors.primary,
          colors.onPrimary,
        ),
      SuiButtonVariant.primary => (
          colors.disabledPrimaryButton,
          colors.disabledOnPrimaryButton,
        ),
      SuiButtonVariant.secondary when enabled => (
          colors.surfaceContainer,
          colors.onSurfaceContainer,
        ),
      SuiButtonVariant.secondary => (
          colors.surfaceContainer,
          colors.disabledOnPrimaryButton,
        ),
    };
    foreground = _readableForeground(background, foreground);

    final content = child ??
        Text(
          label!,
          style: theme.textStyles.button,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );

    return DefaultTextStyle.merge(
      style: TextStyle(color: foreground),
      child: IconTheme.merge(
        data: IconThemeData(color: foreground),
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(SuiTokens.radius.pill),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (leading != null) ...[
                      leading!,
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: content),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                  ],
                ),
              ),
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

/// Round 40dp icon button.
class SuiIconButton extends StatelessWidget {
  const SuiIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.tooltip,
    this.color,
  });

  final VoidCallback? onPressed;
  final Widget icon;
  final String? tooltip;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final tint = color ?? colors.onSurfaceContainer;

    Widget button = Material(
      color: Colors.transparent,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Center(
            child: IconTheme.merge(
              data: IconThemeData(color: tint),
              child: icon,
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}
