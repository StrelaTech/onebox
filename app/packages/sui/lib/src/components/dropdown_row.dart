import 'package:material_ui/material_ui.dart';

import '../icons.dart';
import '../theme.dart';
import '../tokens/tokens.dart';
import 'misc.dart';

/// One choice in a [SuiDropdownRow].
class SuiDropdownOption {
  const SuiDropdownOption({required this.label, required this.onSelect});

  final String label;
  final VoidCallback onSelect;
}

/// Row with a drop-down menu: tapping opens a popup with the options. The
/// current selection and an expand arrow sit on the right.
class SuiDropdownRow extends StatelessWidget {
  const SuiDropdownRow({
    super.key,
    required this.icon,
    required this.title,
    required this.selectedLabel,
    required this.options,
    this.subtitle,
  });

  final Widget icon;
  final String title;
  final String selectedLabel;
  final List<SuiDropdownOption> options;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;

    return PopupMenuButton<int>(
      tooltip: '',
      color: colors.surfaceContainerHigh,
      elevation: 12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SuiTokens.radius.lg),
      ),
      padding: EdgeInsets.zero,
      onSelected: (index) => options[index].onSelect(),
      itemBuilder: (context) => [
        for (var i = 0; i < options.length; i++)
          PopupMenuItem<int>(
            value: i,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    options[i].label,
                    style: theme.textStyles.body2.copyWith(
                      color: colors.onSurfaceContainer,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (options[i].label == selectedLabel)
                  SuiIcon(SuiIcons.check, size: 18, color: colors.primary),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            SuiIconTile(
              icon: icon,
              tint: colors.primary,
              background: colors.primaryContainer,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 14, right: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textStyles.headline2.copyWith(
                        color: colors.onSurfaceContainer,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.textStyles.footnote2.copyWith(
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Flexible(
              child: Text(
                selectedLabel,
                style: theme.textStyles.footnote2.copyWith(
                  color: colors.onSurfaceContainerVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: SuiIcon(
                SuiIcons.arrowDown,
                size: 18,
                color: colors.onSurfaceContainerVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
