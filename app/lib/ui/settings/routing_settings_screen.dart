import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../../core_client.dart';
import '../../models.dart';
import '../common.dart';

class RoutingSettingsScreen extends StatefulWidget {
  const RoutingSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
  });

  final AppState app;
  final VoidCallback onClose;

  @override
  State<RoutingSettingsScreen> createState() => _RoutingSettingsScreenState();
}

class _RoutingSettingsScreenState extends State<RoutingSettingsScreen> {
  bool _loadingApps = false;

  AppState get app => widget.app;

  NetworkOptions _patch(NetworkOptions Function(NetworkOptions) fn) {
    final next = fn(app.settings.network);
    app.updateSettings((st) => st.copyWith(network: next));
    return next;
  }

  Future<void> _pickApps({
    required String title,
    required List<String> selected,
    required ValueChanged<List<String>> onApply,
  }) async {
    final s = app.s;
    if (_loadingApps) return;
    setState(() => _loadingApps = true);
    List<AndroidAppInfo> apps;
    try {
      apps = await app.client.listAndroidApps();
    } catch (_) {
      if (mounted) {
        setState(() => _loadingApps = false);
        showToast(context, s.appsLoadFailed);
      }
      return;
    }
    if (!mounted) return;
    setState(() => _loadingApps = false);
    final chosen = Set<String>.from(selected);
    final colors = context.suiColors;
    final search = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final q = search.text.trim().toLowerCase();
            final visible = q.isEmpty
                ? apps
                : apps
                      .where(
                        (a) =>
                            a.label.toLowerCase().contains(q) ||
                            a.packageName.toLowerCase().contains(q),
                      )
                      .toList();
            return SuiDialog(
              title: title,
              onClose: () => Navigator.of(dialogContext).pop(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SuiTextField(
                    controller: search,
                    placeholder: s.serversSearch,
                    onChanged: (_) => setDialogState(() {}),
                    leading: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: SuiIcon(
                        SuiIcons.search,
                        size: 20,
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.appsSelected(chosen.length),
                    style: context.suiTheme.textStyles.footnote2.copyWith(
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: visible.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                s.appsPickerEmpty,
                                textAlign: TextAlign.center,
                                style: context.suiTheme.textStyles.footnote2
                                    .copyWith(
                                      color: colors.onSurfaceContainerVariant,
                                    ),
                              ),
                            )
                          : ListView(
                              shrinkWrap: true,
                              children: [
                                for (final a in visible)
                                  InkWell(
                                    onTap: () => setDialogState(() {
                                      if (chosen.contains(a.packageName)) {
                                        chosen.remove(a.packageName);
                                      } else {
                                        chosen.add(a.packageName);
                                      }
                                    }),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          SuiCheckbox(
                                            value: chosen.contains(
                                              a.packageName,
                                            ),
                                            onChanged: (v) => setDialogState(
                                              () {
                                                if (v == true) {
                                                  chosen.add(a.packageName);
                                                } else {
                                                  chosen.remove(a.packageName);
                                                }
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  a.label,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: context
                                                      .suiTheme
                                                      .textStyles
                                                      .footnote1
                                                      .copyWith(
                                                        color: colors
                                                            .onSurfaceContainer,
                                                      ),
                                                ),
                                                Text(
                                                  a.packageName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: context
                                                      .suiTheme
                                                      .textStyles
                                                      .footnote2
                                                      .copyWith(
                                                        color: colors
                                                            .onSurfaceContainerVariant,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SuiButton(
                    onPressed: () {
                      onApply(chosen.toList()..sort());
                      Navigator.of(dialogContext).pop();
                    },
                    child: Text(
                      s.done,
                      style: context.suiTheme.textStyles.button,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    search.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final colors = context.suiColors;
    final net = app.settings.network;
    final android = Platform.isAndroid;

    return SettingsScaffold(
      title: s.routing,
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Text(
              s.routingApplyHint,
              style: context.suiTheme.textStyles.footnote2.copyWith(
                color: colors.onSurfaceContainerVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SettingsSection(
            title: s.directDomains,
            icon: const SuiIcon(SuiIcons.globe, size: 14),
            child: TextFieldRow(
              icon: const SuiIcon(SuiIcons.globe, size: 19),
              title: s.directDomains,
              subtitle: s.directDomainsHint,
              value: net.directDomains,
              multiline: true,
              placeholder: 'example.com, *.local',
              onChanged: (v) => _patch((n) => n.copyWith(directDomains: v)),
            ),
          ),
          SettingsSection(
            title: s.proxyDomains,
            icon: const SuiIcon(SuiIcons.shield, size: 14),
            child: TextFieldRow(
              icon: const SuiIcon(SuiIcons.shield, size: 19),
              title: s.proxyDomains,
              subtitle: s.proxyDomainsHint,
              value: net.proxyDomains,
              multiline: true,
              placeholder: 'example.org',
              onChanged: (v) => _patch((n) => n.copyWith(proxyDomains: v)),
            ),
          ),
          SettingsSection(
            title: s.directIps,
            icon: const SuiIcon(SuiIcons.wifi, size: 14),
            child: TextFieldRow(
              icon: const SuiIcon(SuiIcons.wifi, size: 19),
              title: s.directIps,
              subtitle: s.directIpsHint,
              value: net.excludedRoutes,
              multiline: true,
              placeholder: '192.168.0.0/16, 10.0.0.0/8',
              onChanged: (v) => _patch((n) => n.copyWith(excludedRoutes: v)),
            ),
          ),
          SettingsSection(
            title: s.proxyIps,
            icon: const SuiIcon(SuiIcons.server, size: 14),
            child: TextFieldRow(
              icon: const SuiIcon(SuiIcons.server, size: 19),
              title: s.proxyIps,
              subtitle: s.proxyIpsHint,
              value: net.proxyIps,
              multiline: true,
              placeholder: '203.0.113.0/24',
              onChanged: (v) => _patch((n) => n.copyWith(proxyIps: v)),
            ),
          ),
          if (android) ...[
            SettingsSection(
              title: s.appsDirect,
              icon: const SuiIcon(SuiIcons.smartphone, size: 14),
              child: ActionRow(
                icon: const SuiIcon(SuiIcons.smartphone, size: 19),
                title: s.appsDirect,
                subtitle: net.directApps.isEmpty
                    ? s.appsDirectHint
                    : '${s.appsDirectHint} · ${s.appsSelected(net.directApps.length)}',
                trailing: SuiBadge(
                  text: '${net.directApps.length}',
                  color: colors.onSurfaceContainerVariant,
                  background: colors.surfaceContainerHigh,
                ),
                showArrow: false,
                onTap: () => _pickApps(
                  title: s.appsDirect,
                  selected: net.directApps,
                  onApply: (ids) => _patch((n) => n.copyWith(directApps: ids)),
                ),
              ),
            ),
            SettingsSection(
              title: s.appsViaVpn,
              icon: const SuiIcon(SuiIcons.shield, size: 14),
              child: ActionRow(
                icon: const SuiIcon(SuiIcons.shield, size: 19),
                title: s.appsViaVpn,
                subtitle: net.proxyApps.isEmpty
                    ? s.appsViaVpnHint
                    : '${s.appsViaVpnHint} · ${s.appsSelected(net.proxyApps.length)}',
                trailing: SuiBadge(
                  text: '${net.proxyApps.length}',
                  color: colors.onSurfaceContainerVariant,
                  background: colors.surfaceContainerHigh,
                ),
                showArrow: false,
                onTap: () => _pickApps(
                  title: s.appsViaVpn,
                  selected: net.proxyApps,
                  onApply: (ids) => _patch((n) => n.copyWith(proxyApps: ids)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
