import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../common.dart';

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
                  icon: const SuiIcon(SuiIcons.eye, size: 19),
                  title: s.viewLogs,
                  subtitle: s.viewLogsHint,
                  onTap: widget.onOpenLogs,
                ),
                const SettingsDivider(),
                ActionRow(
                  icon: const SuiIcon(SuiIcons.upload, size: 19),
                  title: s.importLogs,
                  subtitle: s.importLogsHint,
                  onTap: widget.onShareLogs,
                ),
                const SettingsDivider(),
                ActionRow(
                  icon: const SuiIcon(SuiIcons.trash, size: 19),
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
