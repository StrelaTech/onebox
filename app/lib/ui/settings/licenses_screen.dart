import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../common.dart';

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
