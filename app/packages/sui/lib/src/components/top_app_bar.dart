import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Compact app bar: background under the status bar, optional navigation icon
/// on the left, centred title and actions on the right.
class SuiSmallTopAppBar extends StatelessWidget {
  const SuiSmallTopAppBar({
    super.key,
    required this.title,
    this.titleWidget,
    this.navigationIcon,
    this.actions,
  });

  final String title;

  /// Overrides [title] with a custom widget (for example an animated switcher).
  final Widget? titleWidget;
  final Widget? navigationIcon;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;

    return Material(
      color: colors.background,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: navigationIcon ?? const SizedBox.shrink(),
                ),
              ),
              Expanded(
                child: Center(
                  child: titleWidget ??
                      (title.isEmpty
                          ? const SizedBox.shrink()
                          : Text(
                              title,
                              style: theme.textStyles.headline2.copyWith(
                                color: colors.onBackground,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )),
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: actions ?? const SizedBox.shrink(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
