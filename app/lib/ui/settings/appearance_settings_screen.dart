import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../common.dart';

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
  });
  final AppState app;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final theme = app.settings.theme;
    final themeOptions = [
      ('system', s.themeSystemShort),
      ('light', s.themeLight),
      ('dark', s.themeDark),
      ('green', s.themeGreen),
      ('amoled', s.themeAmoled),
    ];
    final textSizes = [
      (0.85, s.textSizeSmall),
      (1.0, s.textSizeNormal),
      (1.15, s.textSizeLarge),
      (1.3, s.textSizeHuge),
    ];
    final fonts = app.settings.fontScale;
    final lang = app.settings.language;
    final languageOptions = [
      ('auto', s.languageAuto),
      ('ru', s.languageRussian),
      ('en', s.languageEnglish),
      ('fa', s.languagePersian),
      ('zh', s.languageChinese),
    ];
    return SettingsScaffold(
      title: s.appearance,
      onClose: onClose,
      horizontalPadding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: SuiCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  AppDropdownRow(
                    icon: const SuiIcon(SuiIcons.sun, size: 19),
                    title: s.themeTitle,
                    subtitle: s.settingsHint,
                    selectedLabel:
                        themeOptions
                            .where((o) => o.$1 == theme)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.themeSystemShort,
                    options: [
                      for (final o in themeOptions)
                        (
                          o.$2,
                          () => app.updateSettings(
                            (st) => st.copyWith(theme: o.$1),
                          ),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  AppDropdownRow(
                    icon: const SuiIcon(SuiIcons.resize, size: 19),
                    title: s.textSize,
                    subtitle: s.textSizeHint,
                    selectedLabel:
                        textSizes
                            .where((o) => (o.$1 - fonts).abs() < 0.01)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.textSizeNormal,
                    options: [
                      for (final o in textSizes)
                        (
                          o.$2,
                          () => app.updateSettings(
                            (st) => st.copyWith(fontScale: o.$1),
                          ),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  AppDropdownRow(
                    icon: const SuiIcon(SuiIcons.chat, size: 19),
                    title: s.language,
                    subtitle: s.languageHint,
                    selectedLabel:
                        languageOptions
                            .where((o) => o.$1 == lang)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.languageAuto,
                    options: [
                      for (final o in languageOptions)
                        (
                          o.$2,
                          () => app.updateSettings(
                            (st) => st.copyWith(language: o.$1),
                          ),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  ToggleRow(
                    icon: const SuiIcon(SuiIcons.activity, size: 19),
                    title: s.animations,
                    subtitle: s.animationsHint,
                    checked: app.settings.animations,
                    onChanged: (v) =>
                        app.updateSettings((st) => st.copyWith(animations: v)),
                  ),
                  if (Platform.isAndroid) ...[
                    const SettingsDivider(startIndent: 18),
                    ToggleRow(
                      icon: const SuiIcon(SuiIcons.home, size: 19),
                      title: s.simplifiedBottomBar,
                      subtitle: s.simplifiedBottomBarHint,
                      checked: app.settings.simplifiedBottomBar,
                      onChanged: (v) => app.updateSettings(
                        (st) => st.copyWith(simplifiedBottomBar: v),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
