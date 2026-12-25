import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import 'common.dart';
import 'config_transfer_dialog.dart';
import 'import_dialog.dart';

class SubscriptionSettingsScreen extends StatefulWidget {
  const SubscriptionSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
  });

  final AppState app;
  final VoidCallback onClose;

  @override
  State<SubscriptionSettingsScreen> createState() =>
      _SubscriptionSettingsScreenState();
}

class _SubscriptionSettingsScreenState
    extends State<SubscriptionSettingsScreen> {
  late final TextEditingController _agent = TextEditingController(
    text: widget.app.settings.subscriptionUserAgent,
  );

  @override
  void dispose() {
    _agent.dispose();
    super.dispose();
  }

  void _showShare() {
    showDialog<void>(
      context: context,
      builder: (_) => SubscriptionShareDialog(app: widget.app),
    );
  }

  void _showTransfer() {
    showDialog<void>(
      context: context,
      builder: (_) => ConfigTransferDialog(app: widget.app),
    );
  }

  Future<void> _confirmReset() async {
    final s = widget.app.s;
    var understood = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = context.suiColors;
            return SuiDialog(
              title: s.resetSettings,
              onClose: () => Navigator.of(dialogContext).pop(false),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SuiIconTile(
                        icon: SuiIcon(
                          SuiIcons.alert,
                          size: 20,
                          color: colors.error,
                        ),
                        tint: colors.error,
                        background: colors.errorContainer,
                        size: 38,
                        iconSize: 20,
                        corner: 12,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.resetSettingsWarning,
                          style: context.suiTheme.textStyles.footnote1.copyWith(
                            color: colors.onSurfaceContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () => setDialogState(() => understood = !understood),
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          SuiCheckbox(
                            value: understood,
                            onChanged: (v) =>
                                setDialogState(() => understood = v),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              s.resetSettingsConfirm,
                              style: context.suiTheme.textStyles.footnote1
                                  .copyWith(color: colors.onSurfaceContainer),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: SuiButton(
                          variant: SuiButtonVariant.secondary,
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: Text(
                            s.close,
                            style: context.suiTheme.textStyles.button,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SuiButton(
                          onPressed: understood
                              ? () => Navigator.of(dialogContext).pop(true)
                              : null,
                          child: Text(
                            s.resetConfirmAction,
                            style: context.suiTheme.textStyles.button,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (confirmed != true) return;
    try {
      await widget.app.resetAll();
      if (mounted) showToast(context, s.resetDone);
    } catch (_) {
      if (mounted) showToast(context, s.errorNetwork);
    }
  }

  Future<void> _pickExclusions({
    required String title,
    required List<(String id, String label)> options,
    required Set<String> selected,
    required ValueChanged<List<String>> onApply,
  }) async {
    final s = widget.app.s;
    final chosen = Set<String>.from(selected);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = context.suiColors;
            return SuiDialog(
              title: title,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (options.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Text(
                        s.done,
                        textAlign: TextAlign.center,
                        style: context.suiTheme.textStyles.footnote2.copyWith(
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 340),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              for (final o in options)
                                InkWell(
                                  onTap: () => setDialogState(() {
                                    if (chosen.contains(o.$1)) {
                                      chosen.remove(o.$1);
                                    } else {
                                      chosen.add(o.$1);
                                    }
                                  }),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 9,
                                    ),
                                    child: Row(
                                      children: [
                                        SuiCheckbox(
                                          value: chosen.contains(o.$1),
                                          onChanged: (v) => setDialogState(() {
                                            if (v) {
                                              chosen.add(o.$1);
                                            } else {
                                              chosen.remove(o.$1);
                                            }
                                          }),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            o.$2,
                                            style: context
                                                .suiTheme
                                                .textStyles
                                                .footnote1
                                                .copyWith(
                                                  color:
                                                      colors.onSurfaceContainer,
                                                ),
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
                    ),
                  const SizedBox(height: 10),
                  SuiButton(
                    onPressed: () {
                      onApply(chosen.toList());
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
  }

  void _toggleIgnoredMetadata(String key, bool enabled) {
    final app = widget.app;
    app.updateSettings((x) {
      final next = List<String>.from(x.ignoredMetadata);
      if (enabled) {
        next.remove(key);
      } else if (!next.contains(key)) {
        next.add(key);
      }
      return x.copyWith(ignoredMetadata: next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final s = app.s;
    final colors = context.suiColors;
    final st = app.settings;
    final sortOptions = [
      ('subscription', s.sortSubscription),
      ('ping', s.sortPing),
      ('name', s.sortName),
    ];
    final intervalOptions = [
      ('never', s.intervalNever),
      ('30m', s.interval30m),
      ('60m', s.interval60m),
      ('2h', s.interval2h),
      ('6h', s.interval6h),
      ('12h', s.interval12h),
      ('24h', s.interval24h),
    ];
    final defaultAgent = 'OneBox/${app.appInfo.version}';
    final providerOptions = [
      ('', s.allProviders),
      for (final sub in app.subscriptions) (sub.id, sub.title),
    ];
    final selectedProviderLabel =
        providerOptions
            .where((o) => o.$1 == st.onlySubscriptionId)
            .map((o) => o.$2)
            .firstOrNull ??
        s.allProviders;
    final metadataOptions = [
      ('title', s.metadataTitle, SuiIcons.file),
      ('description', s.metadataDescription, SuiIcons.chat),
      ('traffic', s.metadataTraffic, SuiIcons.gauge),
      ('expiry', s.metadataExpiry, SuiIcons.calendar),
      ('updateInterval', s.metadataUpdateInterval, SuiIcons.clock),
      ('supportUrl', s.metadataSupportUrl, SuiIcons.chat),
      ('webPageUrl', s.metadataWebPageUrl, SuiIcons.globe),
    ];

    return SettingsScaffold(
      title: s.subscriptionSettings,
      onClose: widget.onClose,
      horizontalPadding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsSection(
                  title: s.serverSort,
                  icon: const SuiIcon(SuiIcons.filter, size: 15),
                  child: AppDropdownRow(
                    icon: const SuiIcon(SuiIcons.filter, size: 19),
                    title: s.serverSort,
                    subtitle: s.serverSortHint,
                    selectedLabel:
                        sortOptions
                            .where((o) => o.$1 == st.serverSort)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.sortSubscription,
                    options: [
                      for (final o in sortOptions)
                        (
                          o.$2,
                          () => app.updateSettings(
                            (x) => x.copyWith(serverSort: o.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                SettingsSection(
                  title: s.updateInterval,
                  icon: const SuiIcon(SuiIcons.clock, size: 15),
                  child: AppDropdownRow(
                    icon: const SuiIcon(SuiIcons.clock, size: 19),
                    title: s.updateInterval,
                    subtitle: s.updateIntervalHint,
                    selectedLabel:
                        intervalOptions
                            .where((o) => o.$1 == st.updateInterval)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.interval6h,
                    options: [
                      for (final o in intervalOptions)
                        (
                          o.$2,
                          () => app.updateSettings(
                            (x) => x.copyWith(updateInterval: o.$1),
                          ),
                        ),
                    ],
                  ),
                ),
                SettingsSection(
                  title: s.autoSelectServer,
                  icon: const SuiIcon(SuiIcons.gauge, size: 15),
                  child: Column(
                    children: [
                      ToggleRow(
                        icon: const SuiIcon(SuiIcons.gauge, size: 19),
                        title: s.autoSelectServer,
                        subtitle: s.autoSelectServerHint,
                        checked: st.autoSelectServer,
                        onChanged: (v) => app.updateSettings(
                          (x) => x.copyWith(autoSelectServer: v),
                        ),
                      ),
                      if (st.autoSelectServer) ...[
                        const SettingsDivider(),
                        AppDropdownRow(
                          icon: const SuiIcon(SuiIcons.folder, size: 19),
                          title: s.onlyProvider,
                          subtitle: s.onlyProviderHint,
                          selectedLabel: selectedProviderLabel,
                          options: [
                            for (final o in providerOptions)
                              (
                                o.$2,
                                () => app.updateSettings(
                                  (x) => x.copyWith(onlySubscriptionId: o.$1),
                                ),
                              ),
                          ],
                        ),
                        const SettingsDivider(),
                        ActionRow(
                          icon: const SuiIcon(SuiIcons.folder, size: 19),
                          title: s.excludedProviders,
                          subtitle: st.excludedSubscriptions.isEmpty
                              ? s.excludedProvidersHint
                              : s.excludedProvidersHint,
                          trailing: SuiBadge(
                            text: '${st.excludedSubscriptions.length}',
                            color: colors.onSurfaceContainerVariant,
                            background: colors.surfaceContainerHigh,
                          ),
                          showArrow: false,
                          onTap: () => _pickExclusions(
                            title: s.excludedProviders,
                            options: [
                              for (final sub in app.subscriptions)
                                (sub.id, sub.title),
                            ],
                            selected: st.excludedSubscriptions.toSet(),
                            onApply: (ids) => app.updateSettings(
                              (x) => x.copyWith(excludedSubscriptions: ids),
                            ),
                          ),
                        ),
                        const SettingsDivider(),
                        ActionRow(
                          icon: const SuiIcon(SuiIcons.server, size: 19),
                          title: s.excludedServers,
                          subtitle: s.excludedServersHint,
                          trailing: SuiBadge(
                            text: '${st.excludedServers.length}',
                            color: colors.onSurfaceContainerVariant,
                            background: colors.surfaceContainerHigh,
                          ),
                          showArrow: false,
                          onTap: () => _pickExclusions(
                            title: s.excludedServers,
                            options: [
                              for (final sub in app.subscriptions)
                                for (final srv in sub.servers)
                                  (srv.id, '${sub.title} · ${srv.name}'),
                            ],
                            selected: st.excludedServers.toSet(),
                            onApply: (ids) => app.updateSettings(
                              (x) => x.copyWith(excludedServers: ids),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SettingsSection(
                  title: s.userAgent,
                  icon: const SuiIcon(SuiIcons.link, size: 15),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            SuiIconTile(
                              icon: const SuiIcon(SuiIcons.link, size: 19),
                              tint: colors.primary,
                              background: colors.primaryContainer,
                              size: 38,
                              iconSize: 19,
                              corner: 12,
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.userAgent,
                                      style: context
                                          .suiTheme
                                          .textStyles
                                          .headline2
                                          .copyWith(
                                            color: colors.onSurfaceContainer,
                                          ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      s.userAgentHint,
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
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SuiTextField(
                          controller: _agent,
                          placeholder: defaultAgent,
                          onChanged: (v) {
                            app.updateSettings(
                              (x) => x.copyWith(subscriptionUserAgent: v),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          defaultAgent,
                          style: context.suiTheme.textStyles.footnote2.copyWith(
                            color: colors.onSurfaceContainerVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SettingsSection(
                  title: s.pretendHapp,
                  icon: const SuiIcon(SuiIcons.shield, size: 15),
                  child: Column(
                    children: [
                      ToggleRow(
                        icon: const SuiIcon(SuiIcons.shield, size: 19),
                        title: s.pretendHapp,
                        subtitle: s.pretendHappHint,
                        checked: st.happMode,
                        onChanged: (v) => app.updateSettings(
                          (x) => x.copyWith(
                            happMode: v,
                            sendHwid: v ? true : x.sendHwid,
                          ),
                        ),
                      ),
                      const SettingsDivider(),
                      ToggleRow(
                        icon: const SuiIcon(SuiIcons.key, size: 19),
                        title: s.sendHwid,
                        subtitle: st.happMode
                            ? s.sendHwidForced
                            : s.sendHwidHint,
                        checked: st.happMode || st.sendHwid,
                        enabled: !st.happMode,
                        onChanged: (v) =>
                            app.updateSettings((x) => x.copyWith(sendHwid: v)),
                      ),
                    ],
                  ),
                ),
                SettingsSection(
                  title: s.metadataSection,
                  icon: const SuiIcon(SuiIcons.database, size: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                        child: Text(
                          s.metadataHint,
                          style: context.suiTheme.textStyles.footnote2.copyWith(
                            color: colors.onSurfaceContainerVariant,
                          ),
                        ),
                      ),
                      const SettingsDivider(startIndent: 18),
                      for (var i = 0; i < metadataOptions.length; i++) ...[
                        if (i > 0) const SettingsDivider(),
                        ToggleRow(
                          icon: SuiIcon(metadataOptions[i].$3, size: 19),
                          title: metadataOptions[i].$2,
                          checked: !st.ignoresMetadata(metadataOptions[i].$1),
                          onChanged: (v) =>
                              _toggleIgnoredMetadata(metadataOptions[i].$1, v),
                        ),
                      ],
                    ],
                  ),
                ),
                SettingsSection(
                  title: s.importConfigs,
                  icon: const SuiIcon(SuiIcons.file, size: 15),
                  child: ActionRow(
                    icon: const SuiIcon(SuiIcons.file, size: 19),
                    title: s.importConfigs,
                    subtitle: s.importConfigsHint,
                    onTap: _showTransfer,
                  ),
                ),
                SettingsSection(
                  title: s.shareSubscriptions,
                  icon: const SuiIcon(SuiIcons.share, size: 15),
                  child: ActionRow(
                    icon: const SuiIcon(SuiIcons.share, size: 19),
                    title: s.shareSubscriptions,
                    subtitle: s.shareSubscriptionsHint,
                    onTap: _showShare,
                  ),
                ),
                SettingsSection(
                  title: s.resetSettings,
                  icon: SuiIcon(
                    SuiIcons.refresh,
                    size: 15,
                    color: colors.error,
                  ),
                  child: ActionRow(
                    icon: const SuiIcon(SuiIcons.refresh, size: 19),
                    title: s.resetSettings,
                    subtitle: s.resetSettingsHint,
                    tint: colors.error,
                    iconBackground: colors.errorContainer,
                    onTap: _confirmReset,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
