import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../theme.dart';
import '../tokens/tokens.dart';

/// Checkbox with a check mark. Checked state uses the monochrome accent.
class SuiCheckbox extends StatelessWidget {
  const SuiCheckbox({
    super.key,
    required this.value,
    this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? label;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;
    final enabled = onChanged != null;
    final radius = BorderRadius.circular(SuiTokens.radius.sm);

    final box = AnimatedContainer(
      duration: (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
          ? Duration.zero
          : const Duration(milliseconds: 150),
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: value ? colors.primary : colors.surfaceContainer,
        borderRadius: radius,
        border: Border.all(
          color: value ? colors.primary : colors.onSurfaceContainerVariant,
          width: 1.5,
        ),
      ),
      child: value
          ? SuiIcon(SuiIcons.check, size: 15, color: colors.onPrimary)
          : null,
    );

    return Semantics(
      checked: value,
      enabled: enabled,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? () => onChanged!(!value) : null,
          borderRadius: BorderRadius.circular(SuiTokens.radius.sm),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                box,
                if (label != null) ...[
                  const SizedBox(width: 8),
                  DefaultTextStyle.merge(
                    style: theme.textStyles.body2.copyWith(
                      color: enabled
                          ? colors.onSurfaceContainer
                          : colors.onSurfaceContainerVariant,
                    ),
                    child: label!,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
