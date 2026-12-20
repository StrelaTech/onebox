import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../common.dart';

class NetworkSettingsScreen extends StatelessWidget {
  const NetworkSettingsScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final net = app.settings.network;
    final ipOptions = [
      ('auto', s.ipAuto),
      ('ipv4', s.ipv4),
      ('ipv6', s.ipv6),
    ];

    NetworkOptions patch(NetworkOptions Function(NetworkOptions) fn) {
      final next = fn(net);
      app.updateSettings((st) => st.copyWith(network: next));
      return next;
    }

    return SettingsScaffold(
      title: s.network,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsSection(
            title: s.mtu,
            icon: const SuiIcon(SuiIcons.wifi, size: 14),
            child: TextFieldRow(
              icon: const SuiIcon(SuiIcons.wifi, size: 19),
              title: s.mtu,
              subtitle: s.mtuHint,
              value: '${net.mtu}',
              number: true,
              onChanged: (raw) {
                final v = int.tryParse(raw);
                if (v != null) patch((n) => _copyNet(n, mtu: v));
              },
            ),
          ),
          SettingsSection(
            title: s.ipType,
            icon: const SuiIcon(SuiIcons.globe, size: 14),
            child: AppDropdownRow(
              icon: const SuiIcon(SuiIcons.globe, size: 19),
              title: s.ipType,
              subtitle: s.ipTypeHint,
              selectedLabel: ipOptions
                      .where((o) => o.$1 == net.ipType)
                      .map((o) => o.$2)
                      .firstOrNull ??
                  s.ipAuto,
              options: [
                for (final o in ipOptions)
                  (o.$2, () => patch((n) => _copyNet(n, ipType: o.$1))),
              ],
            ),
          ),
          SettingsSection(
            title: s.fragmentation,
            icon: const SuiIcon(SuiIcons.database, size: 14),
            child: Column(
              children: [
                ToggleRow(
                  icon: const SuiIcon(SuiIcons.database, size: 19),
                  title: s.fragmentation,
                  subtitle: s.fragmentationHint,
                  checked: net.fragment.enabled,
                  onChanged: (v) => patch((n) => _copyNet(
                        n,
                        fragment: FragmentOptions(
                          enabled: v,
                          packets: n.fragment.packets,
                          length: n.fragment.length,
                          interval: n.fragment.interval,
                        ),
                      )),
                ),
                if (net.fragment.enabled) ...[
                  TextFieldRow(
                    icon: const SuiIcon(SuiIcons.edit, size: 19),
                    title: s.fragmentPackets,
                    subtitle: s.fragmentPacketsHint,
                    value: net.fragment.packets,
                    onChanged: (v) => patch((n) => _copyNet(
                          n,
                          fragment: FragmentOptions(
                            enabled: n.fragment.enabled,
                            packets: v,
                            length: n.fragment.length,
                            interval: n.fragment.interval,
                          ),
                        )),
                  ),
                  TextFieldRow(
                    icon: const SuiIcon(SuiIcons.edit, size: 19),
                    title: s.fragmentLength,
                    subtitle: s.fragmentLengthHint,
                    value: net.fragment.length,
                    onChanged: (v) => patch((n) => _copyNet(
                          n,
                          fragment: FragmentOptions(
                            enabled: n.fragment.enabled,
                            packets: n.fragment.packets,
                            length: v,
                            interval: n.fragment.interval,
                          ),
                        )),
                  ),
                  TextFieldRow(
                    icon: const SuiIcon(SuiIcons.edit, size: 19),
                    title: s.fragmentInterval,
                    subtitle: s.fragmentIntervalHint,
                    value: net.fragment.interval,
                    onChanged: (v) => patch((n) => _copyNet(
                          n,
                          fragment: FragmentOptions(
                            enabled: n.fragment.enabled,
                            packets: n.fragment.packets,
                            length: n.fragment.length,
                            interval: v,
                          ),
                        )),
                  ),
                ],
              ],
            ),
          ),
          SettingsSection(
            title: s.mux,
            icon: const SuiIcon(SuiIcons.database, size: 14),
            child: ToggleRow(
              icon: const SuiIcon(SuiIcons.database, size: 19),
              title: s.mux,
              subtitle: s.muxHint,
              checked: net.mux.enabled,
              onChanged: (v) => patch((n) => _copyNet(
                    n,
                    mux: MuxOptions(
                      enabled: v,
                      concurrency: n.mux.concurrency,
                      xudpConcurrency: n.mux.xudpConcurrency,
                    ),
                  )),
            ),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

NetworkOptions _copyNet(
  NetworkOptions n, {
  int? mtu,
  String? ipType,
  FragmentOptions? fragment,
  MuxOptions? mux,
  int? idleTimeoutSec,
  String? excludedRoutes,
}) =>
    NetworkOptions(
      mtu: mtu ?? n.mtu,
      ipType: ipType ?? n.ipType,
      fragment: fragment ?? n.fragment,
      mux: mux ?? n.mux,
      idleTimeoutSec: idleTimeoutSec ?? n.idleTimeoutSec,
      excludedRoutes: excludedRoutes ?? n.excludedRoutes,
    );
