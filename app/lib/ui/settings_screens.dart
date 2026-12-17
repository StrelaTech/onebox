import 'dart:async';

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sui/sui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../models.dart';
import 'common.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    super.key,
    required this.app,
    required this.onOpenAppearance,
    required this.onOpenConnection,
    required this.onOpenAdvanced,
    required this.onOpenSubscriptions,
    required this.onOpenDiagnostics,
    required this.onOpenAbout,
  });

  final AppState app;
  final VoidCallback onOpenAppearance;
  final VoidCallback onOpenConnection;
  final VoidCallback onOpenAdvanced;
  final VoidCallback onOpenSubscriptions;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onOpenAbout;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    return SingleChildScrollView(
      child: Column(
        children: [
          _SectionCard(
            title: s.appearance,
            subtitle: s.appearanceHint,
            icon: Icons.wb_sunny_outlined,
            onTap: onOpenAppearance,
          ),
          _SectionCard(
            title: s.connection,
            subtitle: s.connectionHint,
            icon: Icons.bolt_outlined,
            onTap: onOpenConnection,
          ),
          _SectionCard(
            title: s.advanced,
            subtitle: s.advancedHint,
            icon: Icons.timer_outlined,
            onTap: onOpenAdvanced,
          ),
          _SectionCard(
            title: s.subscriptionSettings,
            subtitle: s.subscriptionSettingsHint,
            icon: Icons.folder_outlined,
            onTap: onOpenSubscriptions,
          ),
          _SectionCard(
            title: s.diagnostics,
            subtitle: s.diagnosticsHint,
            icon: Icons.terminal,
            onTap: onOpenDiagnostics,
          ),
          _SectionCard(
            title: s.about,
            subtitle: s.aboutHint,
            icon: Icons.info_outline,
            onTap: onOpenAbout,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SuiCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                SuiIconTile(
                  icon: Icon(icon, size: 19),
                  tint: colors.primary,
                  background: colors.primaryContainer,
                  size: 38,
                  iconSize: 19,
                  corner: 12,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: context.suiTheme.textStyles.headline2
                              .copyWith(color: colors.onSurfaceContainer)),
                      const SizedBox(height: 3),
                      Text(subtitle,
                          style: context.suiTheme.textStyles.footnote2
                              .copyWith(color: colors.onSurfaceContainerVariant)),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward, size: 18, color: colors.onSurfaceContainerVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Appearance ─────────────────────────────────────────────────────────────

class AppearanceSettingsScreen extends StatelessWidget {
  const AppearanceSettingsScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final theme = app.settings.theme;
    final themeOptions = [
      ('system', s.themeSystemShort),
      ('light', s.themeLight),
      ('dark', s.themeDark),
      ('green', s.themeGreen),
      ('amoled', s.themeAmoled),
    ];
    final textSizes = [
      (0.85, s.textSizeSmall),
      (1.0, s.textSizeNormal),
      (1.15, s.textSizeLarge),
      (1.3, s.textSizeHuge),
    ];
    final fonts = app.settings.fontScale;
    final lang = app.settings.language;
    final languageOptions = [
      ('auto', s.languageAuto),
      ('ru', s.languageRussian),
      ('en', s.languageEnglish),
      ('fa', s.languagePersian),
      ('zh', s.languageChinese),
    ];
    return SettingsScaffold(
      title: s.appearance,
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
                    icon: const Icon(Icons.wb_sunny_outlined, size: 19),
                    title: s.themeTitle,
                    subtitle: s.settingsHint,
                    selectedLabel: themeOptions
                            .where((o) => o.$1 == theme)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.themeSystemShort,
                    options: [
                      for (final o in themeOptions)
                        (
                          o.$2,
                          () => app.updateSettings((st) => st.copyWith(theme: o.$1)),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  AppDropdownRow(
                    icon: const Icon(Icons.format_size, size: 19),
                    title: s.textSize,
                    subtitle: s.textSizeHint,
                    selectedLabel: textSizes
                            .where((o) => (o.$1 - fonts).abs() < 0.01)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.textSizeNormal,
                    options: [
                      for (final o in textSizes)
                        (
                          o.$2,
                          () => app.updateSettings((st) => st.copyWith(fontScale: o.$1)),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  AppDropdownRow(
                    icon: const Icon(Icons.chat_bubble_outline, size: 19),
                    title: s.language,
                    subtitle: s.languageHint,
                    selectedLabel: languageOptions
                            .where((o) => o.$1 == lang)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.languageAuto,
                    options: [
                      for (final o in languageOptions)
                        (
                          o.$2,
                          () => app.updateSettings((st) => st.copyWith(language: o.$1)),
                        ),
                    ],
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

// ── Connection ─────────────────────────────────────────────────────────────

class ConnectionSettingsScreen extends StatelessWidget {
  const ConnectionSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
    required this.onOpenPing,
    required this.onOpenNetwork,
  });

  final AppState app;
  final VoidCallback onClose;
  final VoidCallback onOpenPing;
  final VoidCallback onOpenNetwork;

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
                    icon: const Icon(Icons.bolt_outlined, size: 19),
                    title: s.connectionMode,
                    subtitle: s.connectionModeHint,
                    selectedLabel: modeOptions
                            .where((o) => o.$1 == st.connectionMode)
                            .map((o) => o.$2)
                            .firstOrNull ??
                        s.modeTun,
                    options: [
                      for (final o in modeOptions)
                        (
                          o.$2,
                          () => app.updateSettings((x) => x.copyWith(connectionMode: o.$1)),
                        ),
                    ],
                  ),
                  const SettingsDivider(startIndent: 18),
                  ToggleRow(
                    icon: const Icon(Icons.shield_outlined, size: 19),
                    title: s.blockAds,
                    subtitle: s.blockAdsHint,
                    checked: st.blockAds,
                    onChanged: (v) => app.updateSettings((x) => x.copyWith(blockAds: v)),
                  ),
                  const SettingsDivider(),
                  ToggleRow(
                    icon: const Icon(Icons.power_settings_new, size: 19),
                    title: s.autoConnect,
                    subtitle: s.autoConnectHint,
                    checked: st.autoConnect,
                    onChanged: (v) => app.updateSettings((x) => x.copyWith(autoConnect: v)),
                  ),
                  const SettingsDivider(),
                  ToggleRow(
                    icon: const Icon(Icons.smartphone, size: 19),
                    title: s.autoConnectOnBoot,
                    subtitle: s.autoConnectOnBootHint,
                    checked: st.autoConnectOnBoot,
                    onChanged: (v) => app.updateSettings((x) => x.copyWith(autoConnectOnBoot: v)),
                  ),
                  const SettingsDivider(),
                  ToggleRow(
                    icon: const Icon(Icons.shield_outlined, size: 19),
                    title: s.killSwitch,
                    subtitle: s.killSwitchHint,
                    checked: st.killSwitch,
                    onChanged: (v) => app.setKillSwitch(v),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const Icon(Icons.wifi, size: 19),
                    title: s.network,
                    subtitle: s.networkHint,
                    onTap: onOpenNetwork,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const Icon(Icons.speed, size: 19),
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

// ── Diagnostics ────────────────────────────────────────────────────────────

class DiagnosticsSettingsScreen extends StatefulWidget {
  const DiagnosticsSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
    required this.onOpenLogs,
    required this.onShareLogs,
  });

  final AppState app;
  final VoidCallback onClose;
  final VoidCallback onOpenLogs;
  final Future<void> Function() onShareLogs;

  @override
  State<DiagnosticsSettingsScreen> createState() => _DiagnosticsSettingsScreenState();
}

class _DiagnosticsSettingsScreenState extends State<DiagnosticsSettingsScreen> {
  String? _notice;
  Timer? _timer;

  void _showNotice(String text) {
    _timer?.cancel();
    setState(() => _notice = text);
    _timer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.app.s;
    final colors = context.suiColors;
    return SettingsScaffold(
      title: s.diagnostics,
      onClose: widget.onClose,
      horizontalPadding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Text(
              s.logsHint,
              style: context.suiTheme.textStyles.footnote2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
          ),
          const SettingsDivider(startIndent: 22),
          SuiCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ActionRow(
                  icon: const Icon(Icons.visibility_outlined, size: 19),
                  title: s.viewLogs,
                  subtitle: s.viewLogsHint,
                  onTap: widget.onOpenLogs,
                ),
                const SettingsDivider(),
                ActionRow(
                  icon: const Icon(Icons.upload_outlined, size: 19),
                  title: s.importLogs,
                  subtitle: s.importLogsHint,
                  onTap: widget.onShareLogs,
                ),
                const SettingsDivider(),
                ActionRow(
                  icon: const Icon(Icons.delete_outline, size: 19),
                  title: s.clearLogs,
                  subtitle: s.clearLogsHint,
                  tint: colors.error,
                  iconBackground: colors.errorContainer,
                  onTap: () async {
                    await widget.app.clearLogs();
                    _showNotice(s.logsCleared);
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: NoticeBar(notice: _notice),
          ),
        ],
      ),
    );
  }
}

// ── About ──────────────────────────────────────────────────────────────────

class AboutSettingsScreen extends StatefulWidget {
  const AboutSettingsScreen({
    super.key,
    required this.app,
    required this.onClose,
    required this.onOpenLicenses,
  });

  final AppState app;
  final VoidCallback onClose;
  final VoidCallback onOpenLicenses;

  @override
  State<AboutSettingsScreen> createState() => _AboutSettingsScreenState();
}

class _AboutSettingsScreenState extends State<AboutSettingsScreen> {
  String _appVersion = '—';
  String? _notice;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _appVersion = info.version.isEmpty ? '—' : info.version);
    }).catchError((_) {});
  }

  void _showNotice(String text) {
    _timer?.cancel();
    setState(() => _notice = text);
    _timer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.app.s;
    final colors = context.suiColors;
    return SettingsScaffold(
      title: s.about,
      onClose: widget.onClose,
      horizontalPadding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Text(
              s.aboutDescription,
              style: context.suiTheme.textStyles.footnote2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
          ),
          const SettingsDivider(startIndent: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: SuiCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  InfoRow(
                    icon: const Icon(Icons.info_outline, size: 19),
                    title: s.appVersion,
                    value: _appVersion,
                  ),
                  const SettingsDivider(),
                  InfoRow(
                    icon: const Icon(Icons.terminal, size: 19),
                    title: s.coreVersion,
                    value: widget.app.appInfo.coreVersion.isEmpty
                        ? '—'
                        : widget.app.appInfo.coreVersion,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const Icon(Icons.bolt_outlined, size: 19),
                    title: s.githubProject,
                    subtitle: s.githubProjectHint,
                    onTap: () => _openUrl('https://github.com/StrelaTech/onebox'),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const Icon(Icons.chat_bubble_outline, size: 19),
                    title: s.telegramChannel,
                    subtitle: s.telegramChannelHint,
                    onTap: () => _openUrl('https://t.me/StrelaTech'),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const Icon(Icons.insert_drive_file_outlined, size: 19),
                    title: s.licensesTitle,
                    subtitle: s.licensesHint,
                    onTap: widget.onOpenLicenses,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const Icon(Icons.refresh, size: 19),
                    title: s.resetSettings,
                    subtitle: s.resetSettingsHint,
                    tint: colors.error,
                    iconBackground: colors.errorContainer,
                    onTap: () async {
                      try {
                        await widget.app.resetAll();
                        _showNotice(s.resetDone);
                      } catch (_) {
                        if (mounted) _showNotice(s.errorNetwork);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: NoticeBar(notice: _notice),
          ),
        ],
      ),
    );
  }
}

class LicensesScreen extends StatelessWidget {
  const LicensesScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final colors = context.suiColors;
    return SettingsScaffold(
      title: s.licensesTitle,
      onClose: onClose,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.licensesDescription,
              style: context.suiTheme.textStyles.body2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// ── Logs console ───────────────────────────────────────────────────────────

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  Timer? _timer;
  final _scroll = ScrollController();
  final _search = TextEditingController();
  List<LogEntry> _entries = [];
  String _query = '';
  Set<String> _severities = {'D', 'I', 'W', 'E'};
  bool _autoFollow = true;

  static const _all = {'D', 'I', 'W', 'E'};

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (_) => _load());
  }

  Future<void> _load() async {
    try {
      final (_, entries) = await widget.app.logsTail();
      if (!mounted) return;
      if (entries.length != _entries.length ||
          (entries.isNotEmpty && _entries.isNotEmpty && entries.last.text != _entries.last.text)) {
        setState(() => _entries = entries);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  List<LogEntry> get _filtered {
    return _entries.where((e) {
      final sev = e.severity;
      final levelOk = sev == null
          ? (_severities.length == _all.length && _severities.containsAll(_all))
          : _severities.contains(sev);
      final q = _query.trim().toLowerCase();
      return levelOk && (q.isEmpty || e.text.toLowerCase().contains(q));
    }).toList();
  }

  Color _entryColor(LogEntry e, SuiColorScheme colors) {
    switch (e.severity) {
      case 'E':
        return colors.error;
      case 'W':
        return colors.warning;
      case 'D':
      case null:
        return colors.onSurfaceContainerVariant;
      default:
        return colors.onSurfaceContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    final lines = _filtered;
    return ColoredBox(
      color: colors.background,
      child: Column(
        children: [
          SuiSmallTopAppBar(
            title: s.logsConsole,
            navigationIcon: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: SuiIconButton(
                onPressed: widget.onClose,
                icon: const Icon(Icons.close, size: 20),
              ),
            ),
            actions: SuiIconButton(
              onPressed: () async {
                await widget.app.clearLogs();
                await _load();
              },
              icon: Icon(Icons.delete_outline, size: 20, color: colors.onSurfaceContainer),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SuiTextField(
              controller: _search,
              placeholder: s.logsSearch,
              onChanged: (v) => setState(() => _query = v),
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Icon(Icons.search, size: 20, color: colors.onSurfaceContainerVariant),
              ),
              trailing: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                      icon: Icon(Icons.close, size: 20, color: colors.onSurfaceContainerVariant),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                _LevelChip(
                  label: s.logsFilterAll,
                  selected: _severities.length == _all.length && _severities.containsAll(_all),
                  onTap: () => setState(() => _severities = {..._all}),
                ),
                for (final sev in ['D', 'I', 'W', 'E']) ...[
                  const SizedBox(width: 8),
                  _LevelChip(
                    label: sev,
                    selected: _severities.contains(sev),
                    onTap: () => setState(() {
                      if (_severities.contains(sev)) {
                        _severities.remove(sev);
                      } else {
                        _severities.add(sev);
                      }
                    }),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SuiCard(
                      padding: const EdgeInsets.all(14),
                      child: _entries.isEmpty
                          ? Center(
                              child: Text(
                                s.logsConsoleEmpty,
                                textAlign: TextAlign.center,
                                style: context.suiTheme.textStyles.body2
                                    .copyWith(color: colors.onSurfaceContainerVariant),
                              ),
                            )
                          : lines.isEmpty
                              ? Center(
                                  child: Text(
                                    s.logsNoMatches,
                                    textAlign: TextAlign.center,
                                    style: context.suiTheme.textStyles.body2
                                        .copyWith(color: colors.onSurfaceContainerVariant),
                                  ),
                                )
                              : NotificationListener<ScrollNotification>(
                                  onNotification: (n) {
                                    if (n is UserScrollNotification) {
                                      final atEnd =
                                          !_scroll.hasClients || _scroll.position.pixels >= _scroll.position.maxScrollExtent - 24;
                                      if (_autoFollow != atEnd) setState(() => _autoFollow = atEnd);
                                    }
                                    return false;
                                  },
                                  child: ListView.builder(
                                    controller: _scroll,
                                    itemCount: lines.length,
                                    itemBuilder: (context, i) => Text(
                                      lines[i].text,
                                      style: context.suiTheme.textStyles.footnote2.copyWith(
                                        fontFamily: 'monospace',
                                        color: _entryColor(lines[i], colors),
                                      ),
                                    ),
                                  ),
                                ),
                    ),
                  ),
                  if (lines.isNotEmpty && !_autoFollow)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Material(
                        color: colors.surfaceContainerHigh,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            setState(() => _autoFollow = true);
                            if (_scroll.hasClients) {
                              _scroll.jumpTo(_scroll.position.maxScrollExtent);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Icon(
                              Icons.keyboard_arrow_down,
                              size: 20,
                              color: colors.onSurfaceContainer,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: context.suiTheme.textStyles.footnote1.copyWith(
              color: selected ? colors.onPrimary : colors.onSurfaceContainer,
            ),
          ),
        ),
      ),
    );
  }
}
