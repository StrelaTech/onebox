import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'generated_tokens.dart';

/// Semantic colour palette. Text colour is not baked into typography.
@immutable
class SuiColorScheme {
  const SuiColorScheme({
    required this.background,
    required this.onBackground,
    required this.onBackgroundVariant,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.onSurfaceContainer,
    required this.onSurfaceContainerVariant,
    required this.onSurfaceVariantSummary,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.error,
    required this.errorContainer,
    required this.warning,
    required this.disabledPrimary,
    required this.disabledOnPrimary,
    required this.disabledPrimaryButton,
    required this.disabledOnPrimaryButton,
    required this.dividerLine,
    required this.switchTrackUnchecked,
    required this.switchThumbUnchecked,
    required this.pressedOverlay,
  });

  final Color background;
  final Color onBackground;
  final Color onBackgroundVariant;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color onSurfaceContainer;
  final Color onSurfaceContainerVariant;
  final Color onSurfaceVariantSummary;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color secondary;
  final Color onSecondary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color error;
  final Color errorContainer;

  /// Amber accent used for warnings.
  final Color warning;
  final Color disabledPrimary;
  final Color disabledOnPrimary;
  final Color disabledPrimaryButton;
  final Color disabledOnPrimaryButton;
  final Color dividerLine;
  final Color switchTrackUnchecked;
  final Color switchThumbUnchecked;
  final Color pressedOverlay;

  /// Content colour for a given container fill, or null when the container is
  /// not part of the palette.
  Color? contentColorFor(Color container) {
    if (container == primary) return onPrimary;
    if (container == secondary) return onSecondary;
    if (container == primaryContainer) return onPrimaryContainer;
    if (container == secondaryContainer) return onSecondaryContainer;
    if (container == surfaceContainer || container == surfaceContainerHigh) {
      return onSurfaceContainer;
    }
    return null;
  }
}

/// Type scale. Colour comes from the surrounding content colour.
@immutable
class SuiTextStyles {
  const SuiTextStyles({
    required this.headline1,
    required this.headline2,
    required this.body1,
    required this.body2,
    required this.footnote1,
    required this.footnote2,
    required this.button,
  });

  final TextStyle headline1;
  final TextStyle headline2;
  final TextStyle body1;
  final TextStyle body2;
  final TextStyle footnote1;
  final TextStyle footnote2;
  final TextStyle button;
}

/// 4-based spacing scale.
@immutable
class SuiSpacing {
  const SuiSpacing();

  double get xs => GeneratedSpacingTokens.xs;
  double get sm => GeneratedSpacingTokens.sm;
  double get md => GeneratedSpacingTokens.md;
  double get lg => GeneratedSpacingTokens.lg;
  double get xl => GeneratedSpacingTokens.xl;
  double get xxl => GeneratedSpacingTokens.xxl;
  double get xxxl => GeneratedSpacingTokens.xxxl;
  double get huge => GeneratedSpacingTokens.huge;
}

/// Corner radius scale.
@immutable
class SuiRadius {
  const SuiRadius();

  double get sm => GeneratedRadiusTokens.sm;
  double get md => GeneratedRadiusTokens.md;
  double get lg => GeneratedRadiusTokens.lg;
  double get xl => GeneratedRadiusTokens.xl;
  double get pill => GeneratedRadiusTokens.pill;
}

FontWeight _fontWeight(int value) {
  switch (value) {
    case 100:
      return FontWeight.w100;
    case 200:
      return FontWeight.w200;
    case 300:
      return FontWeight.w300;
    case 400:
      return FontWeight.w400;
    case 500:
      return FontWeight.w500;
    case 600:
      return FontWeight.w600;
    case 700:
      return FontWeight.w700;
    case 800:
      return FontWeight.w800;
    case 900:
      return FontWeight.w900;
    default:
      return FontWeight.normal;
  }
}

TextStyle _style({
  required double fontSize,
  required double lineHeight,
  required int fontWeight,
  required double letterSpacing,
  required double scale,
}) {
  final scaledSize = fontSize * scale;
  return TextStyle(
    fontSize: scaledSize,
    height: lineHeight / fontSize,
    fontWeight: _fontWeight(fontWeight),
    letterSpacing: letterSpacing * scale,
  );
}

const _lightColors = SuiColorScheme(
  background: Color(GeneratedColorTokens.lightBackground),
  onBackground: Color(GeneratedColorTokens.lightOnBackground),
  onBackgroundVariant: Color(GeneratedColorTokens.lightOnBackgroundVariant),
  surfaceContainer: Color(GeneratedColorTokens.lightSurfaceContainer),
  surfaceContainerHigh: Color(GeneratedColorTokens.lightSurfaceContainerHigh),
  onSurfaceContainer: Color(GeneratedColorTokens.lightOnSurfaceContainer),
  onSurfaceContainerVariant: Color(
    GeneratedColorTokens.lightOnSurfaceContainerVariant,
  ),
  onSurfaceVariantSummary: Color(
    GeneratedColorTokens.lightOnSurfaceVariantSummary,
  ),
  primary: Color(GeneratedColorTokens.lightPrimary),
  onPrimary: Color(GeneratedColorTokens.lightOnPrimary),
  primaryContainer: Color(GeneratedColorTokens.lightPrimaryContainer),
  onPrimaryContainer: Color(GeneratedColorTokens.lightOnPrimaryContainer),
  secondary: Color(GeneratedColorTokens.lightSecondary),
  onSecondary: Color(GeneratedColorTokens.lightOnSecondary),
  secondaryContainer: Color(GeneratedColorTokens.lightSecondaryContainer),
  onSecondaryContainer: Color(GeneratedColorTokens.lightOnSecondaryContainer),
  error: Color(GeneratedColorTokens.lightError),
  errorContainer: Color(GeneratedColorTokens.lightErrorContainer),
  warning: Color(GeneratedColorTokens.lightWarning),
  disabledPrimary: Color(GeneratedColorTokens.lightDisabledPrimary),
  disabledOnPrimary: Color(GeneratedColorTokens.lightDisabledOnPrimary),
  disabledPrimaryButton: Color(GeneratedColorTokens.lightDisabledPrimaryButton),
  disabledOnPrimaryButton: Color(
    GeneratedColorTokens.lightDisabledOnPrimaryButton,
  ),
  dividerLine: Color(GeneratedColorTokens.lightDividerLine),
  switchTrackUnchecked: Color(GeneratedColorTokens.lightSwitchTrackUnchecked),
  switchThumbUnchecked: Color(GeneratedColorTokens.lightSwitchThumbUnchecked),
  pressedOverlay: Color(GeneratedColorTokens.lightPressedOverlay),
);

const _darkColors = SuiColorScheme(
  background: Color(GeneratedColorTokens.darkBackground),
  onBackground: Color(GeneratedColorTokens.darkOnBackground),
  onBackgroundVariant: Color(GeneratedColorTokens.darkOnBackgroundVariant),
  surfaceContainer: Color(GeneratedColorTokens.darkSurfaceContainer),
  surfaceContainerHigh: Color(GeneratedColorTokens.darkSurfaceContainerHigh),
  onSurfaceContainer: Color(GeneratedColorTokens.darkOnSurfaceContainer),
  onSurfaceContainerVariant: Color(
    GeneratedColorTokens.darkOnSurfaceContainerVariant,
  ),
  onSurfaceVariantSummary: Color(
    GeneratedColorTokens.darkOnSurfaceVariantSummary,
  ),
  primary: Color(GeneratedColorTokens.darkPrimary),
  onPrimary: Color(GeneratedColorTokens.darkOnPrimary),
  primaryContainer: Color(GeneratedColorTokens.darkPrimaryContainer),
  onPrimaryContainer: Color(GeneratedColorTokens.darkOnPrimaryContainer),
  secondary: Color(GeneratedColorTokens.darkSecondary),
  onSecondary: Color(GeneratedColorTokens.darkOnSecondary),
  secondaryContainer: Color(GeneratedColorTokens.darkSecondaryContainer),
  onSecondaryContainer: Color(GeneratedColorTokens.darkOnSecondaryContainer),
  error: Color(GeneratedColorTokens.darkError),
  errorContainer: Color(GeneratedColorTokens.darkErrorContainer),
  warning: Color(GeneratedColorTokens.darkWarning),
  disabledPrimary: Color(GeneratedColorTokens.darkDisabledPrimary),
  disabledOnPrimary: Color(GeneratedColorTokens.darkDisabledOnPrimary),
  disabledPrimaryButton: Color(GeneratedColorTokens.darkDisabledPrimaryButton),
  disabledOnPrimaryButton: Color(
    GeneratedColorTokens.darkDisabledOnPrimaryButton,
  ),
  dividerLine: Color(GeneratedColorTokens.darkDividerLine),
  switchTrackUnchecked: Color(GeneratedColorTokens.darkSwitchTrackUnchecked),
  switchThumbUnchecked: Color(GeneratedColorTokens.darkSwitchThumbUnchecked),
  pressedOverlay: Color(GeneratedColorTokens.darkPressedOverlay),
);

/// Applies the text scale from accessibility settings to every type style.
SuiTextStyles _textStyles(double scale) {
  return SuiTextStyles(
    headline1: _style(
      fontSize: GeneratedTypographyTokens.headline1FontSize,
      lineHeight: GeneratedTypographyTokens.headline1LineHeight,
      fontWeight: GeneratedTypographyTokens.headline1FontWeight,
      letterSpacing: GeneratedTypographyTokens.headline1LetterSpacing,
      scale: scale,
    ),
    headline2: _style(
      fontSize: GeneratedTypographyTokens.headline2FontSize,
      lineHeight: GeneratedTypographyTokens.headline2LineHeight,
      fontWeight: GeneratedTypographyTokens.headline2FontWeight,
      letterSpacing: GeneratedTypographyTokens.headline2LetterSpacing,
      scale: scale,
    ),
    body1: _style(
      fontSize: GeneratedTypographyTokens.body1FontSize,
      lineHeight: GeneratedTypographyTokens.body1LineHeight,
      fontWeight: GeneratedTypographyTokens.body1FontWeight,
      letterSpacing: GeneratedTypographyTokens.body1LetterSpacing,
      scale: scale,
    ),
    body2: _style(
      fontSize: GeneratedTypographyTokens.body2FontSize,
      lineHeight: GeneratedTypographyTokens.body2LineHeight,
      fontWeight: GeneratedTypographyTokens.body2FontWeight,
      letterSpacing: GeneratedTypographyTokens.body2LetterSpacing,
      scale: scale,
    ),
    footnote1: _style(
      fontSize: GeneratedTypographyTokens.footnote1FontSize,
      lineHeight: GeneratedTypographyTokens.footnote1LineHeight,
      fontWeight: GeneratedTypographyTokens.footnote1FontWeight,
      letterSpacing: GeneratedTypographyTokens.footnote1LetterSpacing,
      scale: scale,
    ),
    footnote2: _style(
      fontSize: GeneratedTypographyTokens.footnote2FontSize,
      lineHeight: GeneratedTypographyTokens.footnote2LineHeight,
      fontWeight: GeneratedTypographyTokens.footnote2FontWeight,
      letterSpacing: GeneratedTypographyTokens.footnote2LetterSpacing,
      scale: scale,
    ),
    button: _style(
      fontSize: GeneratedTypographyTokens.buttonFontSize,
      lineHeight: GeneratedTypographyTokens.buttonLineHeight,
      fontWeight: GeneratedTypographyTokens.buttonFontWeight,
      letterSpacing: GeneratedTypographyTokens.buttonLetterSpacing,
      scale: scale,
    ),
  );
}

/// Public entry point for token values.
abstract final class SuiTokens {
  static const SuiColorScheme lightColors = _lightColors;
  static const SuiColorScheme darkColors = _darkColors;
  static const SuiSpacing spacing = SuiSpacing();
  static const SuiRadius radius = SuiRadius();

  static SuiColorScheme colors(bool darkTheme) =>
      darkTheme ? darkColors : lightColors;

  static SuiTextStyles textStyles({double fontScale = 1}) =>
      _textStyles(fontScale);
}
