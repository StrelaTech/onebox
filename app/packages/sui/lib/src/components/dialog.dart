import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens/tokens.dart';

/// Centred dialog with a rounded card — the Flutter counterpart of the
/// Compose `SuiDialog`. Tap on the barrier or the back button dismisses it.
class SuiDialog extends StatelessWidget {
  const SuiDialog({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = context.suiTheme;
    final colors = theme.colors;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Material(
        color: colors.background,
        borderRadius: BorderRadius.circular(SuiTokens.radius.xl),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: theme.textStyles.headline2.copyWith(
                  color: colors.onBackground,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

/// Shows a [SuiDialog] above the current route.
Future<T?> showSuiDialog<T>({
  required BuildContext context,
  required String title,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) =>
        SuiDialog(title: title, child: builder(dialogContext)),
  );
}
