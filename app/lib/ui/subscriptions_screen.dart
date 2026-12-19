import 'package:flutter/material.dart';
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
  State<SubscriptionSettingsScreen> createState() => _SubscriptionSettingsScreenState();
}

class _SubscriptionSettingsScreenState extends State<SubscriptionSettingsScreen> {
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
                    selectedLabel: sortOptions
                            .where((o) => o.$1 == st.serverSort)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.sortSubscription,
                    options: [
                      for (final o in sortOptions)
                        (
                          o.$2,
                          () => app.updateSettings((x) => x.copyWith(serverSort: o.$1)),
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
                    selectedLabel: intervalOptions
                            .where((o) => o.$1 == st.updateInterval)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.intervalNever,
                    options: [
                      for (final o in intervalOptions)
                        (
                          o.$2,
                          () => app.updateSettings((x) => x.copyWith(updateInterval: o.$1)),
                        ),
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
                                      style: context.suiTheme.textStyles.headline2
                                          .copyWith(color: colors.onSurfaceContainer),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      s.userAgentHint,
                                      style: context.suiTheme.textStyles.footnote2
                                          .copyWith(color: colors.onSurfaceContainerVariant),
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
                            app.updateSettings((x) => x.copyWith(subscriptionUserAgent: v));
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          defaultAgent,
                          style: context.suiTheme.textStyles.footnote2
                              .copyWith(color: colors.onSurfaceContainerVariant),
                        ),
                      ],
                    ),
                  ),
                ),
                SettingsSection(
                  title: s.pretendHapp,
                  icon: const SuiIcon(SuiIcons.shield, size: 15),
                  child: ToggleRow(
                    icon: const SuiIcon(SuiIcons.shield, size: 19),
                    title: s.pretendHapp,
                    subtitle: s.pretendHappHint,
                    checked: st.happMode,
                    onChanged: (v) => app.updateSettings(
                      (x) => x.copyWith(happMode: v),
                    ),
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
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
