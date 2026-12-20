import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Bottom navigation bar: background under the system navigation bar, a top
/// divider and a row of [SuiNavigationBarItem]s.
class SuiNavigationBar extends StatelessWidget {
  const SuiNavigationBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;

    return Material(
      color: colors.background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 0.5,
            width: double.infinity,
            color: colors.dividerLine.withValues(alpha: 0.6),
          ),
          SizedBox(height: 58, child: Row(children: children)),
          SafeArea(top: false, child: const SizedBox(width: double.infinity)),
        ],
      ),
    );
  }
}

/// Navigation item: icon + label. Selected tabs use the filled icon, others
/// the outline icon.
class SuiNavigationBarItem extends StatelessWidget {
  const SuiNavigationBarItem({
    super.key,
    required this.selected,
    required this.onTap,
    required this.icon,
    this.selectedIcon,
    required this.label,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget icon;
  final Widget? selectedIcon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;
    final tint = selected ? colors.onBackground : colors.onBackgroundVariant;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: IconTheme.merge(
                data: IconThemeData(color: tint, size: 24),
                child: selected ? (selectedIcon ?? icon) : icon,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: theme.textStyles.footnote2.copyWith(color: tint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
