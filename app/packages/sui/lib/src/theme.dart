import 'package:material_ui/material_ui.dart';

import 'tokens/tokens.dart';

/// Resolved SUI theme values: colour scheme and type scale.
@immutable
class SuiThemeData {
  const SuiThemeData({
    required this.colors,
    required this.textStyles,
    required this.isDark,
  });

  final SuiColorScheme colors;
  final SuiTextStyles textStyles;
  final bool isDark;

  /// Reads the nearest [SuiTheme] from the widget tree.
  static SuiThemeData of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SuiThemeScope>();
    assert(scope != null, 'No SuiTheme found in context.');
    return scope!.data;
  }
}

class _SuiThemeScope extends InheritedWidget {
  const _SuiThemeScope({required this.data, required super.child});

  final SuiThemeData data;

  @override
  bool updateShouldNotify(_SuiThemeScope oldWidget) => data != oldWidget.data;
}

/// Flutter theme for SUI. The accent is monochrome: black on the light theme
/// and white on the dark one. Colours and typography come from [SuiTokens],
/// generated from `tokens/tokens.json` and shared with the Compose and React
/// implementations.
class SuiTheme extends StatelessWidget {
  const SuiTheme({
    super.key,
    required this.darkTheme,
    this.fontScale = 1,
    this.colors,
    required this.child,
  });

  final bool darkTheme;
  final double fontScale;

  /// Optional palette override (e.g. green/AMOLED themes of an app).
  final SuiColorScheme? colors;
  final Widget child;

  /// Access tokens inside widgets: `SuiTheme.of(context).colors`.
  static SuiThemeData of(BuildContext context) => SuiThemeData.of(context);

  @override
  Widget build(BuildContext context) {
    final data = SuiThemeData(
      colors: colors ?? SuiTokens.colors(darkTheme),
      textStyles: SuiTokens.textStyles(fontScale: fontScale),
      isDark: darkTheme,
    );
    final scheme = data.colors;

    return _SuiThemeScope(
      data: data,
      child: Material(
        color: scheme.background,
        child: DefaultTextStyle(
          style: data.textStyles.body1.copyWith(color: scheme.onBackground),
          child: IconTheme(
            data: IconThemeData(color: scheme.onBackground),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Convenience extension: `context.suiTheme` / `context.suiColors`.
extension SuiThemeContext on BuildContext {
  SuiThemeData get suiTheme => SuiTheme.of(this);

  SuiColorScheme get suiColors => SuiTheme.of(this).colors;

  SuiTextStyles get suiTextStyles => SuiTheme.of(this).textStyles;
}
