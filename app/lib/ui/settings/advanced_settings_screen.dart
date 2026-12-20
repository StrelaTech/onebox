import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../../models.dart';
import '../common.dart';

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
