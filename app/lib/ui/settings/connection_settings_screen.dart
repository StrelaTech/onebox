import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../common.dart';

class ConnectionSettingsScreen extends StatelessWidget {
  const ConnectionSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
    required this.onOpenPing,
    required this.onOpenNetwork,
    required this.onOpenRouting,
  });

  final AppState app;
  final VoidCallback onClose;
  final VoidCallback onOpenPing;
  final VoidCallback onOpenNetwork;
  final VoidCallback onOpenRouting;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final st = app.settings;
    final modeOptions = [
      ('tun', s.modeTun),
      ('proxy', s.modeProxy),
      ('tun+proxy', s.modeTunPlusProxy),
    ];
    return SettingsScaffold(
      title: s.connection,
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
                    icon: const SuiIcon(SuiIcons.zap, size: 19),
                    title: s.connectionMode,
                    subtitle: s.connectionModeHint,
                    selectedLabel:
                        modeOptions
                            .where((o) => o.$1 == st.connectionMode)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.modeTun,
                    options: [
                      for (final o in modeOptions)
                        (
                          o.$2,
                          () => app.updateSettings(
                            (x) => x.copyWith(connectionMode: o.$1),
                          ),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  ToggleRow(
                    icon: const SuiIcon(SuiIcons.shield, size: 19),
                    title: s.blockAds,
                    subtitle: s.blockAdsHint,
                    checked: st.blockAds,
                    onChanged: (v) =>
                        app.updateSettings((x) => x.copyWith(blockAds: v)),
                  ),
                  const SettingsDivider(),
                  ToggleRow(
                    icon: const SuiIcon(SuiIcons.power, size: 19),
                    title: s.autoConnect,
                    subtitle: s.autoConnectHint,
                    checked: st.autoConnect,
                    onChanged: (v) =>
                        app.updateSettings((x) => x.copyWith(autoConnect: v)),
                  ),
                  const SettingsDivider(),
                  ToggleRow(
                    icon: const SuiIcon(SuiIcons.smartphone, size: 19),
                    title: s.autoConnectOnBoot,
                    subtitle: s.autoConnectOnBootHint,
                    checked: st.autoConnectOnBoot,
                    onChanged: (v) => app.updateSettings(
                      (x) => x.copyWith(autoConnectOnBoot: v),
                    ),
                  ),
                  const SettingsDivider(),
                  ToggleRow(
                    icon: const SuiIcon(SuiIcons.shield, size: 19),
                    title: s.killSwitch,
                    subtitle: s.killSwitchHint,
                    checked: st.killSwitch,
                    onChanged: (v) => app.setKillSwitch(v),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.globe, size: 19),
                    title: s.routing,
                    subtitle: s.routingHint,
                    onTap: onOpenRouting,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.wifi, size: 19),
                    title: s.network,
                    subtitle: s.networkHint,
                    onTap: onOpenNetwork,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.gauge, size: 19),
                    title: s.settingsPing,
                    subtitle: s.settingsPingHint,
                    onTap: onOpenPing,
                  ),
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
