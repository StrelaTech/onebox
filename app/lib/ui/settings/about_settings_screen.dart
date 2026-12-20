import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sui/sui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_state.dart';
import '../common.dart';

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
                    icon: const SuiIcon(SuiIcons.info, size: 19),
                    title: s.appVersion,
                    value: _appVersion,
                  ),
                  const SettingsDivider(),
                  InfoRow(
                    icon: const SuiIcon(SuiIcons.terminal, size: 19),
                    title: s.coreVersion,
                    value: widget.app.appInfo.coreVersion.isEmpty
                        ? '—'
                        : widget.app.appInfo.coreVersion,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.zap, size: 19),
                    title: s.githubProject,
                    subtitle: s.githubProjectHint,
                    onTap: () => _openUrl('https://github.com/StrelaTech/onebox'),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.globe, size: 19),
                    title: s.website,
                    subtitle: 'strelatech.github.io/onebox',
                    onTap: () => _openUrl('https://strelatech.github.io/onebox/'),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.chat, size: 19),
                    title: s.telegramChannel,
                    subtitle: s.telegramChannelHint,
                    onTap: () => _openUrl('https://t.me/StrelaTech'),
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.file, size: 19),
                    title: s.licensesTitle,
                    subtitle: s.licensesHint,
                    onTap: widget.onOpenLicenses,
                  ),
                  const SettingsDivider(),
                  ActionRow(
                    icon: const SuiIcon(SuiIcons.refresh, size: 19),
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
