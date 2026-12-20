import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens/tokens.dart';

/// HyperOS-style switch: a track with a sliding thumb.
class SuiSwitch extends StatelessWidget {
  const SuiSwitch({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final enabled = onChanged != null;
    final duration = (MediaQuery.maybeOf(context)?.disableAnimations ?? false)
        ? Duration.zero
        : const Duration(milliseconds: 150);

    return Semantics(
      toggled: value,
      enabled: enabled,
      child: GestureDetector(
        onTap: enabled ? () => onChanged!(!value) : null,
        child: AnimatedContainer(
          duration: duration,
          width: 52,
          height: 32,
          decoration: BoxDecoration(
            color: value ? colors.primary : colors.switchTrackUnchecked,
            borderRadius: BorderRadius.circular(SuiTokens.radius.pill),
          ),
          child: AnimatedAlign(
            duration: duration,
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: AnimatedContainer(
                duration: duration,
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: value ? colors.onPrimary : colors.switchThumbUnchecked,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
