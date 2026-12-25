import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';

class SettingsTab extends StatefulWidget {
  const SettingsTab({
    super.key,
    required this.app,
    required this.onOpenAppearance,
    required this.onOpenConnection,
    required this.onOpenAdvanced,
    required this.onOpenRouting,
    required this.onOpenSubscriptions,
    required this.onOpenDiagnostics,
    required this.onOpenFaq,
    required this.onOpenAbout,
  });

  final AppState app;
  final VoidCallback onOpenAppearance;
  final VoidCallback onOpenConnection;
  final VoidCallback onOpenAdvanced;
  final VoidCallback onOpenRouting;
  final VoidCallback onOpenSubscriptions;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onOpenFaq;
  final VoidCallback onOpenAbout;

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<_SettingSearchEntry> _entries() {
    final s = widget.app.s;
    return [
      _SettingSearchEntry(
        s.appearance,
        s.appearanceHint,
        'тема theme язык language анимации animations размер текста font',
        SuiIcons.sun,
        widget.onOpenAppearance,
      ),
      _SettingSearchEntry(
        s.themeTitle,
        s.settingsHint,
        'theme тема оформления',
        SuiIcons.moon,
        widget.onOpenAppearance,
      ),
      _SettingSearchEntry(
        s.language,
        s.languageHint,
        'language язык',
        SuiIcons.chat,
        widget.onOpenAppearance,
      ),
      _SettingSearchEntry(
        s.connection,
        s.connectionHint,
        'режим mode tun proxy реклама ads автоподключение kill switch',
        SuiIcons.zap,
        widget.onOpenConnection,
      ),
      _SettingSearchEntry(
        s.routing,
        s.routingHint,
        'маршрутизация routing домены domains ip приложения apps напрямую direct vpn',
        SuiIcons.globe,
        widget.onOpenRouting,
      ),
      _SettingSearchEntry(
        s.directDomains,
        s.directDomainsHint,
        'домены domains напрямую direct исключения exclusions',
        SuiIcons.globe,
        widget.onOpenRouting,
      ),
      _SettingSearchEntry(
        s.appsDirect,
        s.appsDirectHint,
        'приложения apps android напрямую direct vpn',
        SuiIcons.smartphone,
        widget.onOpenRouting,
      ),
      _SettingSearchEntry(
        s.blockAds,
        s.blockAdsHint,
        'ads реклама',
        SuiIcons.shield,
        widget.onOpenConnection,
      ),
      _SettingSearchEntry(
        s.killSwitch,
        s.killSwitchHint,
        'kill switch',
        SuiIcons.shield,
        widget.onOpenConnection,
      ),
      _SettingSearchEntry(
        s.network,
        s.networkHint,
        'mtu ip фрагментация fragment mux маршруты routes',
        SuiIcons.globe,
        widget.onOpenConnection,
      ),
      _SettingSearchEntry(
        s.settingsPing,
        s.settingsPingHint,
        'ping пинг timeout url метод',
        SuiIcons.gauge,
        widget.onOpenConnection,
      ),
      _SettingSearchEntry(
        s.advanced,
        s.advancedHint,
        'логи logs тайм-аут timeout маршруты routes',
        SuiIcons.timer,
        widget.onOpenAdvanced,
      ),
      _SettingSearchEntry(
        s.subscriptionSettings,
        s.subscriptionSettingsHint,
        'подписки subscriptions серверы сортировка sort user-agent happ hwid метаданные metadata автовыбор auto-select интервал interval ping пинг',
        SuiIcons.folder,
        widget.onOpenSubscriptions,
      ),
      _SettingSearchEntry(
        s.autoSelectServer,
        s.autoSelectServerHint,
        'автовыбор auto select server сервер',
        SuiIcons.gauge,
        widget.onOpenSubscriptions,
      ),
      _SettingSearchEntry(
        s.sendHwid,
        s.sendHwidHint,
        'hwid заголовок header',
        SuiIcons.shield,
        widget.onOpenSubscriptions,
      ),
      _SettingSearchEntry(
        s.pretendHapp,
        s.pretendHappHint,
        'happ маскировка masquerade',
        SuiIcons.shield,
        widget.onOpenSubscriptions,
      ),
      _SettingSearchEntry(
        s.updateInterval,
        s.updateIntervalHint,
        'обновление update interval',
        SuiIcons.clock,
        widget.onOpenSubscriptions,
      ),
      _SettingSearchEntry(
        s.metadataSection,
        s.metadataHint,
        'метаданные metadata заголовки headers',
        SuiIcons.database,
        widget.onOpenSubscriptions,
      ),
      _SettingSearchEntry(
        s.diagnostics,
        s.diagnosticsHint,
        'диагностика logs логи',
        SuiIcons.terminal,
        widget.onOpenDiagnostics,
      ),
      _SettingSearchEntry(
        s.faq,
        s.faqHint,
        'faq вопросы помощь',
        SuiIcons.chat,
        widget.onOpenFaq,
      ),
      _SettingSearchEntry(
        s.about,
        s.aboutHint,
        'о приложении версия version лицензии licenses github',
        SuiIcons.info,
        widget.onOpenAbout,
      ),
      _SettingSearchEntry(
        s.licensesTitle,
        s.licensesHint,
        'лицензии licenses gpl mit mpl apache bsd',
        SuiIcons.file,
        widget.onOpenAbout,
      ),
    ];
  }

  List<_SettingSearchEntry> _filtered() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return _entries().where((e) {
      final haystack = '${e.title} ${e.subtitle} ${e.keywords}'.toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.app.s;
    final colors = context.suiColors;
    final results = _filtered();
    final searching = _query.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: SuiTextField(
            controller: _search,
            placeholder: s.settingsSearch,
            onChanged: (v) => setState(() => _query = v),
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: SuiIcon(
                SuiIcons.search,
                size: 20,
                color: colors.onSurfaceContainerVariant,
              ),
            ),
            trailing: _query.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                    icon: SuiIcon(
                      SuiIcons.close,
                      size: 20,
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: searching
                  ? [
                      if (results.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            s.settingsNoResults,
                            textAlign: TextAlign.center,
                            style: context.suiTheme.textStyles.body2.copyWith(
                              color: colors.onSurfaceContainerVariant,
                            ),
                          ),
                        )
                      else
                        for (final e in results)
                          _SectionCard(
                            title: e.title,
                            subtitle: e.subtitle,
                            icon: e.icon,
                            onTap: e.onTap,
                          ),
                      const SizedBox(height: 24),
                    ]
                  : [
                      _SectionCard(
                        title: s.appearance,
                        subtitle: s.appearanceHint,
                        icon: SuiIcons.sun,
                        onTap: widget.onOpenAppearance,
                      ),
                      _SectionCard(
                        title: s.connection,
                        subtitle: s.connectionHint,
                        icon: SuiIcons.zap,
                        onTap: widget.onOpenConnection,
                      ),
                      _SectionCard(
                        title: s.advanced,
                        subtitle: s.advancedHint,
                        icon: SuiIcons.timer,
                        onTap: widget.onOpenAdvanced,
                      ),
                      _SectionCard(
                        title: s.subscriptionSettings,
                        subtitle: s.subscriptionSettingsHint,
                        icon: SuiIcons.folder,
                        onTap: widget.onOpenSubscriptions,
                      ),
                      _SectionCard(
                        title: s.diagnostics,
                        subtitle: s.diagnosticsHint,
                        icon: SuiIcons.terminal,
                        onTap: widget.onOpenDiagnostics,
                      ),
                      _SectionCard(
                        title: s.faq,
                        subtitle: s.faqHint,
                        icon: SuiIcons.chat,
                        onTap: widget.onOpenFaq,
                      ),
                      _SectionCard(
                        title: s.about,
                        subtitle: s.aboutHint,
                        icon: SuiIcons.info,
                        onTap: widget.onOpenAbout,
                      ),
                      const SizedBox(height: 24),
                    ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingSearchEntry {
  const _SettingSearchEntry(
    this.title,
    this.subtitle,
    this.keywords,
    this.icon,
    this.onTap,
  );
  final String title;
  final String subtitle;
  final String keywords;
  final String icon;
  final VoidCallback onTap;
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
  final String icon;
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
                  icon: SuiIcon(icon, size: 19),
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
                      Text(
                        title,
                        style: context.suiTheme.textStyles.headline2.copyWith(
                          color: colors.onSurfaceContainer,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: context.suiTheme.textStyles.footnote2.copyWith(
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                SuiIcon(
                  SuiIcons.arrowRight,
                  size: 18,
                  color: colors.onSurfaceContainerVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
