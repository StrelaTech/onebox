import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';

class SettingsTab extends StatelessWidget {
  const SettingsTab({
    super.key,
    required this.app,
    required this.onOpenAppearance,
    required this.onOpenConnection,
    required this.onOpenAdvanced,
    required this.onOpenSubscriptions,
    required this.onOpenDiagnostics,
    required this.onOpenFaq,
    required this.onOpenAbout,
  });

  final AppState app;
  final VoidCallback onOpenAppearance;
  final VoidCallback onOpenConnection;
  final VoidCallback onOpenAdvanced;
  final VoidCallback onOpenSubscriptions;
  final VoidCallback onOpenDiagnostics;
  final VoidCallback onOpenFaq;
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
            icon: SuiIcons.sun,
            onTap: onOpenAppearance,
          ),
          _SectionCard(
            title: s.connection,
            subtitle: s.connectionHint,
            icon: SuiIcons.zap,
            onTap: onOpenConnection,
          ),
          _SectionCard(
            title: s.advanced,
            subtitle: s.advancedHint,
            icon: SuiIcons.timer,
            onTap: onOpenAdvanced,
          ),
          _SectionCard(
            title: s.subscriptionSettings,
            subtitle: s.subscriptionSettingsHint,
            icon: SuiIcons.folder,
            onTap: onOpenSubscriptions,
          ),
          _SectionCard(
            title: s.diagnostics,
            subtitle: s.diagnosticsHint,
            icon: SuiIcons.terminal,
            onTap: onOpenDiagnostics,
          ),
          _SectionCard(
            title: s.faq,
            subtitle: s.faqHint,
            icon: SuiIcons.chat,
            onTap: onOpenFaq,
          ),
          _SectionCard(
            title: s.about,
            subtitle: s.aboutHint,
            icon: SuiIcons.info,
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
                SuiIcon(SuiIcons.arrowRight, size: 18, color: colors.onSurfaceContainerVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
