# SUI for Flutter

Flutter layer of the SUI design kit. It consumes the same
`tokens/tokens.json` as the Compose Multiplatform and React layers through
generated Dart constants in `lib/src/tokens/generated_tokens.dart`.

## Usage

Add the package as a path (or git) dependency:

```yaml
dependencies:
  sui:
    path: ../flutter
```

```dart
import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _agreed = true;

  @override
  Widget build(BuildContext context) {
    return SuiTheme(
      darkTheme: MediaQuery.of(context).platformBrightness == Brightness.dark,
      child: Scaffold(
        body: Builder(
          builder: (context) {
            final theme = SuiTheme.of(context);
            return Column(
              children: [
                SuiText('Hello', style: theme.textStyles.headline1),
                SuiCard(
                  child: SuiCheckbox(
                    value: _agreed,
                    onChanged: (value) => setState(() => _agreed = value),
                    label: const Text('I agree to the terms'),
                  ),
                ),
                SuiButton(
                  label: 'Continue',
                  onPressed: () {},
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
```

Components: `SuiText`, `SuiButton` (`primary` / `secondary`),
`SuiIconButton`, `SuiTextField`, `SuiCheckbox`, `SuiSwitch`, `SuiCard`,
`SuiSurface`, `SuiSmallTopAppBar`, `SuiNavigationBar`,
`SuiNavigationBarItem`, `SuiDialog` / `showSuiDialog`, `SuiBadge`,
`SuiSectionTitle`, `SuiIconTile`, `SuiInlineMessage`, `SuiDropdownRow`,
`SuiHorizontalDivider`, `SuiCircularProgressIndicator`,
`SuiLinearProgressIndicator`, `SuiInfiniteProgressIndicator`.

Token access: `SuiTokens.lightColors`, `SuiTokens.darkColors`,
`SuiTokens.textStyles(fontScale: 1.0)`, `SuiTokens.spacing`,
`SuiTokens.radius`, or from a widget via `context.suiColors`,
`context.suiTextStyles` and `SuiTheme.of(context)`.

## Demo

```bash
cd flutter/example
flutter pub get
flutter run -d chrome
```

The example shows the light and dark themes side by side, mirroring the
Compose desktop demo.

## Regenerate tokens

```bash
node scripts/generate-tokens.mjs
```

Writes `flutter/lib/src/tokens/generated_tokens.dart`; never edit it by hand.
