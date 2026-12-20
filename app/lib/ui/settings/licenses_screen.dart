import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../../l10n/licenses.dart';
import '../common.dart';
import '../motion.dart';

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
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.licensesDescription,
              style: context.suiTheme.textStyles.body2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
            const SizedBox(height: 22),
            SuiSectionTitle(
              text: s.licensesFull,
              icon: const SuiIcon(SuiIcons.file, size: 14),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < licenseDocuments.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _LicenseCard(document: licenseDocuments[i]),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _LicenseCard extends StatefulWidget {
  const _LicenseCard({required this.document});
  final LicenseDocument document;

  @override
  State<_LicenseCard> createState() => _LicenseCardState();
}

class _LicenseCardState extends State<_LicenseCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final doc = widget.document;
    return SuiCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    SuiIconTile(
                      icon: const SuiIcon(SuiIcons.file, size: 19),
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
                            doc.title,
                            style: context.suiTheme.textStyles.headline2
                                .copyWith(color: colors.onSurfaceContainer),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            doc.components,
                            style: context.suiTheme.textStyles.footnote2
                                .copyWith(color: colors.onSurfaceContainerVariant),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: Motion.of(const Duration(milliseconds: 240)),
                      curve: Curves.easeOutBack,
                      child: SuiIcon(
                        SuiIcons.arrowDown,
                        size: 16,
                        color: colors.onSurfaceContainerVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: Motion.of(const Duration(milliseconds: 220)),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SuiHorizontalDivider(color: colors.dividerLine),
                        const SizedBox(height: 12),
                        SelectableText(
                          doc.text,
                          style: context.suiTheme.textStyles.footnote2.copyWith(
                                color: colors.onSurfaceContainerVariant,
                                fontFamily: 'monospace',
                                fontSize: 11.5,
                                height: 1.4,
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
