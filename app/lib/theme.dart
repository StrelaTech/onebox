import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import 'l10n/strings.dart';

const baseFontScale = 0.9;

const greenColors = SuiColorScheme(
  background: Color(0xFF0B1510),
  onBackground: Color(0xFFE8F5EC),
  onBackgroundVariant: Color(0xFF8FAE9B),
  surfaceContainer: Color(0xFF14231A),
  surfaceContainerHigh: Color(0xFF1D3226),
  onSurfaceContainer: Color(0xFFEAF7EF),
  onSurfaceContainerVariant: Color(0xFF93B5A0),
  onSurfaceVariantSummary: Color(0xFF7E9E8B),
  primary: Color(0xFF34C77B),
  onPrimary: Color(0xFF04130A),
  primaryContainer: Color(0xFF1D4A31),
  onPrimaryContainer: Color(0xFFD6F5E3),
  secondary: Color(0xFF34C77B),
  onSecondary: Color(0xFF04130A),
  secondaryContainer: Color(0xFF173828),
  onSecondaryContainer: Color(0xFFD6F5E3),
  error: Color(0xFFFF5C55),
  errorContainer: Color(0xFF3A1715),
  warning: Color(0xFFE7C15A),
  disabledPrimary: Color(0xFF2E4A3B),
  disabledOnPrimary: Color(0xFF7D9A8A),
  disabledPrimaryButton: Color(0xFF22382C),
  disabledOnPrimaryButton: Color(0xFF7D9A8A),
  dividerLine: Color(0xFF243B2E),
  switchTrackUnchecked: Color(0xFF2C4436),
  switchThumbUnchecked: Color(0xFF9BB8A8),
  pressedOverlay: Color(0x1F34C77B),
);

const amoledColors = SuiColorScheme(
  background: Color(0xFF000000),
  onBackground: Color(0xFFFFFFFF),
  onBackgroundVariant: Color(0xFF8A8A8E),
  surfaceContainer: Color(0xFF0A0A0A),
  surfaceContainerHigh: Color(0xFF141414),
  onSurfaceContainer: Color(0xFFF5F5F5),
  onSurfaceContainerVariant: Color(0xFF8A8A8E),
  onSurfaceVariantSummary: Color(0xFF6E6E73),
  primary: Color(0xFFFFFFFF),
  onPrimary: Color(0xFF000000),
  primaryContainer: Color(0xFF1E1E1E),
  onPrimaryContainer: Color(0xFFFFFFFF),
  secondary: Color(0xFFFFFFFF),
  onSecondary: Color(0xFF000000),
  secondaryContainer: Color(0xFF141414),
  onSecondaryContainer: Color(0xFFFFFFFF),
  error: Color(0xFFFF453A),
  errorContainer: Color(0xFF2A0F0D),
  warning: Color(0xFFE7A23E),
  disabledPrimary: Color(0xFF333333),
  disabledOnPrimary: Color(0xFF777777),
  disabledPrimaryButton: Color(0xFF222222),
  disabledOnPrimaryButton: Color(0xFF666666),
  dividerLine: Color(0xFF1F1F1F),
  switchTrackUnchecked: Color(0xFF2A2A2A),
  switchThumbUnchecked: Color(0xFF9A9A9A),
  pressedOverlay: Color(0x14FFFFFF),
);

bool isDarkTheme(String theme, bool systemDark) {
  switch (theme) {
    case 'light':
      return false;
    case 'dark':
    case 'green':
    case 'amoled':
      return true;
    default:
      return systemDark;
  }
}

SuiColorScheme resolveColors(String theme, bool systemDark) {
  switch (theme) {
    case 'green':
      return greenColors;
    case 'amoled':
      return amoledColors;
    default:
      return SuiTokens.colors(isDarkTheme(theme, systemDark));
  }
}

const runningColor = Color(0xFF34C759);
const startingColor = Color(0xFFFF9F0A);
const stoppedColor = Color(0xFF8E8E93);
const errorColor = Color(0xFFFF3B30);

Color statusColor(String state) {
  switch (state) {
    case 'running':
      return runningColor;
    case 'starting':
      return startingColor;
    case 'error':
      return errorColor;
    default:
      return stoppedColor;
  }
}

/// Wraps the app in the SUI theme with custom palettes, scaled typography and RTL.
class OneBoxTheme extends StatelessWidget {
  const OneBoxTheme({
    super.key,
    required this.theme,
    required this.language,
    required this.fontScale,
    required this.systemDark,
    required this.child,
  });

  final String theme;
  final AppLanguage language;
  final double fontScale;
  final bool systemDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = isDarkTheme(theme, systemDark);
    final resolved = language == AppLanguage.auto
        ? AppLanguage.resolve(language, WidgetsBinding.instance.platformDispatcher.locale.languageCode)
        : language;
    final rtl = resolved == AppLanguage.fa;
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: SuiTheme(
        darkTheme: dark,
        colors: resolveColors(theme, systemDark),
        fontScale: fontScale * baseFontScale,
        child: child,
      ),
    );
  }
}
