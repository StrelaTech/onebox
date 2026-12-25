import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../common.dart';

class PingSettingsScreen extends StatefulWidget {
  const PingSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
  });
  final AppState app;
  final VoidCallback onClose;

  @override
  State<PingSettingsScreen> createState() => _PingSettingsScreenState();
}

class _PingSettingsScreenState extends State<PingSettingsScreen> {
  late final TextEditingController _customUrl;
  late bool _editingCustom;

  static const _presets = [
    ('https://www.gstatic.com/generate_204', 'google'),
    ('https://cp.cloudflare.com/generate_204', 'cloudflare'),
    ('https://github.com/robots.txt', 'github'),
  ];

  @override
  void initState() {
    super.initState();
    final url = widget.app.settings.pingTestUrl;
    _editingCustom = !_presets.any((p) => p.$1 == url);
    _customUrl = TextEditingController(text: url);
  }

  @override
  void dispose() {
    _customUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final s = app.s;
    final colors = context.suiColors;
    final st = app.settings;
    final methodOptions = [
      ('get', s.pingMethodGet),
      ('head', s.pingMethodHead),
      ('tcp', s.pingMethodTcp),
      ('icmp', s.pingMethodIcmp),
    ];
    final httpModeOptions = [
      ('default', s.pingHttpDefault),
      ('double', s.pingHttpDouble),
      ('keep-alive', s.pingHttpKeepAlive),
    ];
    final presets = [
      (_presets[0].$1, s.pingUrlPresetGoogle),
      (_presets[1].$1, s.pingUrlPresetCloudflare),
      (_presets[2].$1, s.pingUrlPresetGithub),
    ];
    final timeoutOptions = [1000, 2000, 3000, 5000, 10000];
    String timeoutLabel(int ms) {
      final sec = ms ~/ 1000;
      if (ms % 1000 == 0 && sec >= 1 && sec <= 10) return s.pingSeconds(sec);
      return s.pingMs(ms);
    }

    final selectedPresetLabel = _editingCustom
        ? s.pingUrlOther
        : presets
                  .where((p) => p.$1 == st.pingTestUrl)
                  .map((p) => p.$2)
                  .firstOrNull ??
              st.pingTestUrl;

    return SettingsScaffold(
      title: s.pingScreenTitle,
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSection(
            title: s.pingMethod,
            icon: const SuiIcon(SuiIcons.send, size: 14),
            child: AppDropdownRow(
              icon: const SuiIcon(SuiIcons.send, size: 19),
              title: s.pingMethod,
              selectedLabel:
                  methodOptions
                      .where((o) => o.$1 == st.pingMethod)
                      .map((o) => o.$2)
                      .firstOrNull ??
                  s.pingMethodGet,
              options: [
                for (final o in methodOptions)
                  (
                    o.$2,
                    () =>
                        app.updateSettings((x) => x.copyWith(pingMethod: o.$1)),
                  ),
              ],
            ),
          ),
          SettingsSection(
            title: s.pingHttpMode,
            icon: const SuiIcon(SuiIcons.activity, size: 14),
            child: AppDropdownRow(
              icon: const SuiIcon(SuiIcons.activity, size: 19),
              title: s.pingHttpMode,
              subtitle: s.pingHttpModeHint,
              selectedLabel:
                  httpModeOptions
                      .where((o) => o.$1 == st.pingHttpMode)
                      .map((o) => o.$2)
                      .firstOrNull ??
                  s.pingHttpDefault,
              options: [
                for (final o in httpModeOptions)
                  (
                    o.$2,
                    () => app.updateSettings(
                      (x) => x.copyWith(pingHttpMode: o.$1),
                    ),
                  ),
              ],
            ),
          ),
          SettingsSection(
            title: s.pingTimeout,
            icon: const SuiIcon(SuiIcons.clock, size: 14),
            child: AppDropdownRow(
              icon: const SuiIcon(SuiIcons.clock, size: 19),
              title: s.pingTimeout,
              subtitle: s.pingTimeoutHint,
              selectedLabel: timeoutLabel(st.pingTimeoutMs),
              options: [
                for (final ms in timeoutOptions)
                  (
                    timeoutLabel(ms),
                    () => app.updateSettings(
                      (x) => x.copyWith(pingTimeoutMs: ms),
                    ),
                  ),
              ],
            ),
          ),
          SettingsSection(
            title: s.pingUrlTest,
            icon: const SuiIcon(SuiIcons.link, size: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppDropdownRow(
                  icon: const SuiIcon(SuiIcons.link, size: 19),
                  title: s.pingUrlTest,
                  subtitle: s.pingUrlTestHint,
                  selectedLabel: selectedPresetLabel,
                  options: [
                    for (final p in presets)
                      (
                        p.$2,
                        () {
                          setState(() {
                            _editingCustom = false;
                            _customUrl.text = p.$1;
                          });
                          app.updateSettings(
                            (x) => x.copyWith(pingTestUrl: p.$1),
                          );
                        },
                      ),
                    (
                      s.pingUrlOther,
                      () => setState(() => _editingCustom = true),
                    ),
                  ],
                ),
                if (_editingCustom)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        SuiIconTile(
                          icon: const SuiIcon(SuiIcons.edit, size: 19),
                          tint: colors.onSurfaceContainerVariant,
                          background: colors.surfaceContainerHigh,
                          size: 38,
                          iconSize: 19,
                          corner: 12,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: SuiTextField(
                            controller: _customUrl,
                            placeholder: s.pingUrlLabel,
                            onChanged: (v) => app.updateSettings(
                              (x) => x.copyWith(pingTestUrl: v),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                  child: Text(
                    s.pingUrlHint,
                    style: context.suiTheme.textStyles.footnote2.copyWith(
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
