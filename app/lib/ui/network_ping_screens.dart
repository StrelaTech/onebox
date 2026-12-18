import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../models.dart';
import 'common.dart';

class AdvancedSettingsScreen extends StatelessWidget {
  const AdvancedSettingsScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final colors = context.suiColors;
    final net = app.settings.network;
    final retention = app.settings.logRetention;
    final retentionOptions = [
      ('forever', s.retentionForever),
      ('1d', s.retention1d),
      ('3d', s.retention3d),
      ('7d', s.retention7d),
      ('14d', s.retention14d),
      ('30d', s.retention30d),
    ];
    return SettingsScaffold(
      title: s.advanced,
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              s.advancedApplyHint,
              style: context.suiTheme.textStyles.footnote2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
          ),
          SettingsSection(
            title: s.advancedConnections,
            icon: const SuiIcon(SuiIcons.timer, size: 14),
            child: Column(
              children: [
                TextFieldRow(
                  icon: const SuiIcon(SuiIcons.timer, size: 19),
                  title: s.idleTimeout,
                  subtitle: s.idleTimeoutHint,
                  value: '${net.idleTimeoutSec}',
                  number: true,
                  onChanged: (raw) {
                    final v = int.tryParse(raw);
                    if (v != null) {
                      app.updateSettings((st) => st.copyWith(
                          network: NetworkOptions(
                        mtu: st.network.mtu,
                        ipType: st.network.ipType,
                        fragment: st.network.fragment,
                        mux: st.network.mux,
                        idleTimeoutSec: v,
                        excludedRoutes: st.network.excludedRoutes,
                      )));
                    }
                  },
                ),
                TextFieldRow(
                  icon: const SuiIcon(SuiIcons.gauge, size: 19),
                  title: s.maxTcpConnections,
                  subtitle: s.maxTcpConnectionsHint,
                  value: '${net.mux.concurrency}',
                  number: true,
                  onChanged: (raw) {
                    final v = int.tryParse(raw);
                    if (v != null) {
                      app.updateSettings((st) => st.copyWith(
                          network: NetworkOptions(
                        mtu: st.network.mtu,
                        ipType: st.network.ipType,
                        fragment: st.network.fragment,
                        mux: MuxOptions(
                          enabled: st.network.mux.enabled,
                          concurrency: v,
                          xudpConcurrency: st.network.mux.xudpConcurrency,
                        ),
                        idleTimeoutSec: st.network.idleTimeoutSec,
                        excludedRoutes: st.network.excludedRoutes,
                      )));
                    }
                  },
                ),
                TextFieldRow(
                  icon: const SuiIcon(SuiIcons.gauge, size: 19),
                  title: s.maxUdpConnections,
                  subtitle: s.maxUdpConnectionsHint,
                  value: '${net.mux.xudpConcurrency}',
                  number: true,
                  onChanged: (raw) {
                    final v = int.tryParse(raw);
                    if (v != null) {
                      app.updateSettings((st) => st.copyWith(
                          network: NetworkOptions(
                        mtu: st.network.mtu,
                        ipType: st.network.ipType,
                        fragment: st.network.fragment,
                        mux: MuxOptions(
                          enabled: st.network.mux.enabled,
                          concurrency: st.network.mux.concurrency,
                          xudpConcurrency: v,
                        ),
                        idleTimeoutSec: st.network.idleTimeoutSec,
                        excludedRoutes: st.network.excludedRoutes,
                      )));
                    }
                  },
                ),
              ],
            ),
          ),
          SettingsSection(
            title: s.logsStorage,
            icon: const SuiIcon(SuiIcons.database, size: 14),
            child: AppDropdownRow(
              icon: const SuiIcon(SuiIcons.clock, size: 19),
              title: s.logRetention,
              subtitle: s.logRetentionHint,
              selectedLabel: retentionOptions
                      .where((o) => o.$1 == retention)
                      .map((o) => o.$2)
                      .firstOrNull ??
                  s.retention7d,
              options: [
                for (final o in retentionOptions)
                  (
                    o.$2,
                    () => app.updateSettings((st) => st.copyWith(logRetention: o.$1)),
                  ),
              ],
            ),
          ),
          SettingsSection(
            title: s.excludedRoutes,
            icon: const SuiIcon(SuiIcons.mapPin, size: 14),
            child: TextFieldRow(
              icon: const SuiIcon(SuiIcons.mapPin, size: 19),
              title: s.excludedRoutes,
              subtitle: s.excludedRoutesHint,
              placeholder: s.excludedRoutesPlaceholder,
              value: net.excludedRoutes,
              multiline: true,
              onChanged: (v) {
                app.updateSettings((st) => st.copyWith(
                    network: NetworkOptions(
                  mtu: st.network.mtu,
                  ipType: st.network.ipType,
                  fragment: st.network.fragment,
                  mux: st.network.mux,
                  idleTimeoutSec: st.network.idleTimeoutSec,
                  excludedRoutes: v,
                )));
              },
            ),
          ),
        ],
      ),
    );
  }
}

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

class PingSettingsScreen extends StatefulWidget {
  const PingSettingsScreen({super.key, required this.app, required this.onClose});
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
              selectedLabel: methodOptions
                      .where((o) => o.$1 == st.pingMethod)
                      .map((o) => o.$2)
                      .firstOrNull ??
                  s.pingMethodGet,
              options: [
                for (final o in methodOptions)
                  (
                    o.$2,
                    () => app.updateSettings((x) => x.copyWith(pingMethod: o.$1)),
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
                    () => app.updateSettings((x) => x.copyWith(pingTimeoutMs: ms)),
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
                          app.updateSettings((x) => x.copyWith(pingTestUrl: p.$1));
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
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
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
                            onChanged: (v) =>
                                app.updateSettings((x) => x.copyWith(pingTestUrl: v)),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
                  child: Text(
                    s.pingUrlHint,
                    style: context.suiTheme.textStyles.footnote2
                        .copyWith(color: colors.onSurfaceContainerVariant),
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
