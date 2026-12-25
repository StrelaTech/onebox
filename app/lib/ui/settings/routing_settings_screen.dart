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
  bool _refreshingGeoIP = false;
  bool _refreshingGeoSite = false;

  AppState get app => widget.app;

  NetworkOptions _patch(NetworkOptions Function(NetworkOptions) fn) {
    final next = fn(app.settings.network);
    app.updateSettings((st) => st.copyWith(network: next));
    return next;
  }

  void _selectGeoIP(String provider, String label) {
    app.updateSettings((st) => st.copyWith(geoipProvider: provider));
    if (mounted) showToast(context, '${app.s.geoipSelected}: $label');
  }

  void _selectGeoSite(String provider, String label) {
    app.updateSettings((st) => st.copyWith(geositeProvider: provider));
    if (mounted) showToast(context, '${app.s.geositeSelected}: $label');
  }

  Future<void> _refreshGeoIP() async {
    if (_refreshingGeoIP) return;
    final s = app.s;
    setState(() => _refreshingGeoIP = true);
    try {
      await app.refreshGeoIP();
      if (mounted) showToast(context, s.geoipDownloaded);
    } catch (_) {
      if (mounted) showToast(context, s.geoipDownloadFailed);
    } finally {
      if (mounted) setState(() => _refreshingGeoIP = false);
    }
  }

  Future<void> _refreshGeoSite() async {
    if (_refreshingGeoSite) return;
    final s = app.s;
    setState(() => _refreshingGeoSite = true);
    try {
      await app.refreshGeoSite();
      if (mounted) showToast(context, s.geositeDownloaded);
    } catch (_) {
      if (mounted) showToast(context, s.geositeDownloadFailed);
    } finally {
      if (mounted) setState(() => _refreshingGeoSite = false);
    }
  }

  Future<(String, String)?> _showAddGeoDialog({
    required String title,
    required String urlPlaceholder,
    required String hint,
    required String invalidText,
  }) async {
    final s = app.s;
    final colors = context.suiColors;
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            void submit() {
              final name = nameCtrl.text.trim();
              final url = urlCtrl.text.trim();
              final uri = Uri.tryParse(url);
              if (name.isEmpty ||
                  url.isEmpty ||
                  uri == null ||
                  uri.host.isEmpty ||
                  (uri.scheme != 'http' && uri.scheme != 'https')) {
                setDialogState(() => error = invalidText);
                return;
              }
              Navigator.of(dialogContext).pop((name, url));
            }

            return SuiDialog(
              title: title,
              onClose: () => Navigator.of(dialogContext).pop(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SuiTextField(
                    controller: nameCtrl,
                    placeholder: s.geoipName,
                    onChanged: (_) {
                      if (error != null) setDialogState(() => error = null);
                    },
                  ),
                  const SizedBox(height: 10),
                  SuiTextField(
                    controller: urlCtrl,
                    placeholder: urlPlaceholder,
                    leading: Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: SuiIcon(
                        SuiIcons.link,
                        size: 20,
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                    onChanged: (_) {
                      if (error != null) setDialogState(() => error = null);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hint,
                    style: context.suiTheme.textStyles.footnote2.copyWith(
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      error!,
                      style: context.suiTheme.textStyles.footnote2.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SuiButton(
                    onPressed: submit,
                    child: Text(
                      s.addSubscriptionAction,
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
    nameCtrl.dispose();
    urlCtrl.dispose();
    return result;
  }

  Future<void> _addCustomGeoIP() async {
    final s = app.s;
    final result = await _showAddGeoDialog(
      title: s.geoipAddCustom,
      urlPlaceholder: s.geoipUrl,
      hint: s.geoipAddCustomHint,
      invalidText: s.geoipInvalid,
    );
    if (result == null) return;
    final (name, url) = result;
    _storeCustomGeoSource(isGeoSite: false, name: name, url: url);
    if (mounted) showToast(context, s.geoipAdded);
  }

  Future<void> _addCustomGeoSite() async {
    final s = app.s;
    final result = await _showAddGeoDialog(
      title: s.geositeAddCustom,
      urlPlaceholder: s.geositeUrl,
      hint: s.geositeAddCustomHint,
      invalidText: s.geositeInvalid,
    );
    if (result == null) return;
    final (name, url) = result;
    _storeCustomGeoSource(isGeoSite: true, name: name, url: url);
    if (mounted) showToast(context, s.geositeAdded);
  }

  void _storeCustomGeoSource({
    required bool isGeoSite,
    required String name,
    required String url,
  }) {
    app.updateSettings((st) {
      final list = List<GeoIPSource>.from(
        isGeoSite ? st.geositeCustom : st.geoipCustom,
      );
      final existing = list.indexWhere((e) => e.url == url);
      if (existing >= 0) {
        final id = list[existing].id;
        return isGeoSite
            ? st.copyWith(geositeProvider: id)
            : st.copyWith(geoipProvider: id);
      }
      var id =
          'custom-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
      var suffix = 2;
      while (list.any((e) => e.id == id)) {
        id = '$id-$suffix';
        suffix++;
      }
      list.add(GeoIPSource(id: id, name: name, url: url));
      return isGeoSite
          ? st.copyWith(geositeCustom: list, geositeProvider: id)
          : st.copyWith(geoipCustom: list, geoipProvider: id);
    });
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
    final selectedGeoProvider = app.settings.geoipProvider;
    final selectedGeoLabel = switch (selectedGeoProvider) {
      'loyalsoldier' => s.geoipLoyalsoldier,
      'v2fly' => s.geoipV2fly,
      _ =>
        app.settings.geoipCustom
                .where((e) => e.id == selectedGeoProvider)
                .map((e) => e.name)
                .firstOrNull ??
            s.geoipV2fly,
    };
    final selectedGeoSiteProvider = app.settings.geositeProvider;
    final selectedGeoSiteLabel = switch (selectedGeoSiteProvider) {
      'loyalsoldier' => s.geositeLoyalsoldier,
      'v2fly' => s.geositeV2fly,
      _ =>
        app.settings.geositeCustom
                .where((e) => e.id == selectedGeoSiteProvider)
                .map((e) => e.name)
                .firstOrNull ??
            s.geositeLoyalsoldier,
    };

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
            title: s.geoipSource,
            icon: const SuiIcon(SuiIcons.globe, size: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppDropdownRow(
                  icon: const SuiIcon(SuiIcons.globe, size: 19),
                  title: s.geoipSource,
                  subtitle: s.geoipSourceHint,
                  selectedLabel: selectedGeoLabel,
                  options: [
                    (s.geoipV2fly, () => _selectGeoIP('v2fly', s.geoipV2fly)),
                    (
                      s.geoipLoyalsoldier,
                      () => _selectGeoIP('loyalsoldier', s.geoipLoyalsoldier),
                    ),
                    for (final src in app.settings.geoipCustom)
                      (src.name, () => _selectGeoIP(src.id, src.name)),
                  ],
                ),
                SettingsDivider(startIndent: 18),
                ActionRow(
                  icon: const SuiIcon(SuiIcons.refresh, size: 19),
                  title: s.geoipRefresh,
                  subtitle: selectedGeoLabel,
                  showArrow: false,
                  trailing: _refreshingGeoIP
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: SuiCircularProgressIndicator(
                            size: 20,
                            strokeWidth: 2,
                            fillColor: colors.primary,
                            trackColor: colors.surfaceContainerHigh,
                          ),
                        )
                      : null,
                  onTap: _refreshGeoIP,
                ),
              ],
            ),
          ),
          SettingsSection(
            title: s.geoipCustomSources,
            icon: const SuiIcon(SuiIcons.database, size: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (app.settings.geoipCustom.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    child: Text(
                      s.geoipEmptyCustom,
                      style: context.suiTheme.textStyles.footnote2.copyWith(
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                  )
                else
                  for (var i = 0; i < app.settings.geoipCustom.length; i++) ...[
                    if (i > 0) const SettingsDivider(),
                    ActionRow(
                      icon: const SuiIcon(SuiIcons.link, size: 19),
                      title: app.settings.geoipCustom[i].name,
                      subtitle: app.settings.geoipCustom[i].url,
                      showArrow: false,
                      onTap: () {
                        final src = app.settings.geoipCustom[i];
                        _selectGeoIP(src.id, src.name);
                      },
                      trailing: SuiIconButton(
                        onPressed: () {
                          final src = app.settings.geoipCustom[i];
                          app.updateSettings((st) {
                            final list = st.geoipCustom
                                .where((e) => e.id != src.id)
                                .toList();
                            return st.copyWith(
                              geoipCustom: list,
                              geoipProvider: st.geoipProvider == src.id
                                  ? 'v2fly'
                                  : st.geoipProvider,
                            );
                          });
                        },
                        tooltip: s.geoipDelete,
                        icon: SuiIcon(
                          SuiIcons.trash,
                          size: 19,
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    ),
                  ],
                const SettingsDivider(),
                ActionRow(
                  icon: const SuiIcon(SuiIcons.plus, size: 19),
                  title: s.geoipAddCustom,
                  subtitle: s.geoipAddCustomHint,
                  onTap: _addCustomGeoIP,
                ),
              ],
            ),
          ),
          SettingsSection(
            title: s.geositeSource,
            icon: const SuiIcon(SuiIcons.globe, size: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppDropdownRow(
                  icon: const SuiIcon(SuiIcons.globe, size: 19),
                  title: s.geositeSource,
                  subtitle: s.geositeSourceHint,
                  selectedLabel: selectedGeoSiteLabel,
                  options: [
                    (
                      s.geositeLoyalsoldier,
                      () =>
                          _selectGeoSite('loyalsoldier', s.geositeLoyalsoldier),
                    ),
                    (
                      s.geositeV2fly,
                      () => _selectGeoSite('v2fly', s.geositeV2fly),
                    ),
                    for (final src in app.settings.geositeCustom)
                      (src.name, () => _selectGeoSite(src.id, src.name)),
                  ],
                ),
                SettingsDivider(startIndent: 18),
                ActionRow(
                  icon: const SuiIcon(SuiIcons.refresh, size: 19),
                  title: s.geositeRefresh,
                  subtitle: selectedGeoSiteLabel,
                  showArrow: false,
                  trailing: _refreshingGeoSite
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: SuiCircularProgressIndicator(
                            size: 20,
                            strokeWidth: 2,
                            fillColor: colors.primary,
                            trackColor: colors.surfaceContainerHigh,
                          ),
                        )
                      : null,
                  onTap: _refreshGeoSite,
                ),
              ],
            ),
          ),
          SettingsSection(
            title: s.geositeCustomSources,
            icon: const SuiIcon(SuiIcons.database, size: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (app.settings.geositeCustom.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 16,
                    ),
                    child: Text(
                      s.geositeEmptyCustom,
                      style: context.suiTheme.textStyles.footnote2.copyWith(
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                  )
                else
                  for (
                    var i = 0;
                    i < app.settings.geositeCustom.length;
                    i++
                  ) ...[
                    if (i > 0) const SettingsDivider(),
                    ActionRow(
                      icon: const SuiIcon(SuiIcons.link, size: 19),
                      title: app.settings.geositeCustom[i].name,
                      subtitle: app.settings.geositeCustom[i].url,
                      showArrow: false,
                      onTap: () {
                        final src = app.settings.geositeCustom[i];
                        _selectGeoSite(src.id, src.name);
                      },
                      trailing: SuiIconButton(
                        onPressed: () {
                          final src = app.settings.geositeCustom[i];
                          app.updateSettings((st) {
                            final list = st.geositeCustom
                                .where((e) => e.id != src.id)
                                .toList();
                            return st.copyWith(
                              geositeCustom: list,
                              geositeProvider: st.geositeProvider == src.id
                                  ? 'loyalsoldier'
                                  : st.geositeProvider,
                            );
                          });
                        },
                        tooltip: s.geositeDelete,
                        icon: SuiIcon(
                          SuiIcons.trash,
                          size: 19,
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    ),
                  ],
                const SettingsDivider(),
                ActionRow(
                  icon: const SuiIcon(SuiIcons.plus, size: 19),
                  title: s.geositeAddCustom,
                  subtitle: s.geositeAddCustomHint,
                  onTap: _addCustomGeoSite,
                ),
              ],
            ),
          ),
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
