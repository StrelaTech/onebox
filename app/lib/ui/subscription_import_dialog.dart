import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';
import '../qr_utils.dart';
import 'import_messages.dart';

Future<void> showSubscriptionImportDialog(BuildContext context, AppState app) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (_) => SubscriptionImportDialog(app: app),
  );
}

class SubscriptionImportDialog extends StatefulWidget {
  const SubscriptionImportDialog({super.key, required this.app});
  final AppState app;

  @override
  State<SubscriptionImportDialog> createState() =>
      _SubscriptionImportDialogState();
}

class _SubscriptionImportDialogState extends State<SubscriptionImportDialog> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _messageError = false;

  OneBoxStrings get s => widget.app.s;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(String raw) async {
    final source = raw.trim();
    if (source.isEmpty) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    ImportResult result;
    try {
      result = await widget.app.addText(source);
    } catch (_) {
      result = ImportResult(ok: false, reason: 'network');
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _message = importResultMessage(result, s);
      _messageError = !result.ok;
      final sub = result.subscription;
      if (result.ok &&
          (result.created || (sub != null && sub.isServersProfile))) {
        _controller.clear();
      }
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = (data?.text ?? '').trim();
    if (text.isEmpty) {
      setState(() {
        _message = s.clipboardNoHttpsUrl;
        _messageError = true;
      });
      return;
    }
    final looksRecognized =
        text.toLowerCase().startsWith('http') ||
        text.contains('://') ||
        text.trimLeft().startsWith('{') ||
        text.trimLeft().startsWith('[') ||
        text.startsWith('onebox1:');
    if (!looksRecognized) {
      setState(() {
        _message = s.clipboardNoHttpsUrl;
        _messageError = true;
      });
      return;
    }
    _controller.text = text;
    setState(() => _message = null);
  }

  Future<void> _scan() async {
    final contents = await scanQrCode(context, prompt: s.scanQrPrompt);
    if (!mounted) return;
    if (contents == null || contents.isEmpty) return;
    _controller.text = contents;
    setState(() => _message = null);
    await _submit(contents);
  }

  Future<void> _pickFile() async {
    final text = await pickTextFile();
    if (!mounted) return;
    if (text == null) {
      setState(() {
        _message = s.configsFileReadFailed;
        _messageError = true;
      });
      return;
    }
    _controller.text = text;
    setState(() => _message = null);
    await _submit(text);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return SuiDialog(
      title: s.subscriptionDialogTitle,
      onClose: () => Navigator.of(context).pop(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SuiTextField(
              controller: _controller,
              placeholder: s.subscriptionUrlLabel,
              maxLines: 5,
              enabled: !_loading,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: SuiIcon(
                  SuiIcons.link,
                  size: 20,
                  color: colors.onSurfaceContainerVariant,
                ),
              ),
              trailing: IconButton(
                onPressed: _loading ? null : _paste,
                tooltip: s.pasteFromClipboard,
                icon: SuiIcon(
                  SuiIcons.file,
                  size: 20,
                  color: colors.onSurfaceContainerVariant,
                ),
              ),
              onChanged: (_) {
                if (_message != null) setState(() => _message = null);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DialogAction(
                    icon: SuiIcons.camera,
                    label: s.scanQrAction,
                    enabled: !_loading,
                    onTap: _scan,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DialogAction(
                    icon: SuiIcons.file,
                    label: s.pasteAction,
                    enabled: !_loading,
                    onTap: _paste,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DialogAction(
                    icon: SuiIcons.folder,
                    label: s.fileAction,
                    enabled: !_loading,
                    onTap: _pickFile,
                  ),
                ),
              ],
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                style: context.suiTheme.textStyles.footnote2.copyWith(
                  color: _messageError ? colors.error : colors.primary,
                ),
              ),
            ],
            if (_loading) ...[
              const SizedBox(height: 14),
              const SuiInfiniteProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                s.importingSubscription,
                style: context.suiTheme.textStyles.footnote2.copyWith(
                  color: colors.onSurfaceContainerVariant,
                ),
              ),
            ],
            const SizedBox(height: 18),
            SuiButton(
              onPressed: (_loading || _controller.text.trim().isEmpty)
                  ? null
                  : () => _submit(_controller.text),
              child: Text(
                s.importAction,
                style: context.suiTheme.textStyles.button,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogAction extends StatelessWidget {
  const _DialogAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });
  final String icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SuiIcon(
                icon,
                size: 18,
                color: enabled
                    ? colors.primary
                    : colors.onSurfaceContainerVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.footnote1.copyWith(
                    color: enabled
                        ? colors.primary
                        : colors.onSurfaceContainerVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
