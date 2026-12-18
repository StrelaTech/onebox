import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';

class ServerJsonEditorDialog extends StatefulWidget {
  const ServerJsonEditorDialog({
    super.key,
    required this.app,
    required this.subscriptionId,
    required this.server,
    required this.onSaved,
  });

  final AppState app;
  final String subscriptionId;
  final Server server;
  final VoidCallback onSaved;

  @override
  State<ServerJsonEditorDialog> createState() => _ServerJsonEditorDialogState();
}

class _ServerJsonEditorDialogState extends State<ServerJsonEditorDialog> {
  final _controller = TextEditingController();
  bool _loading = true;
  bool _invalid = false;
  bool _saving = false;

  OneBoxStrings get s => widget.app.s;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    String text = '';
    try {
      text = await widget.app.serverEditableJson(widget.subscriptionId, widget.server.id);
    } catch (_) {}
    if (!mounted) return;
    _controller.text = text;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _invalid = false;
    });
    final updated = await widget.app.updateServerJson(
      widget.subscriptionId,
      widget.server.id,
      _controller.text,
    );
    if (!mounted) return;
    if (updated == null) {
      setState(() {
        _saving = false;
        _invalid = true;
      });
      return;
    }
    widget.onSaved();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final name = widget.server.nameWithoutFlag.trim().isEmpty
        ? widget.server.endpoint
        : widget.server.nameWithoutFlag;
    return SuiDialog(
      title: s.serverJsonTitle(name),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.serverJsonHint,
            style: context.suiTheme.textStyles.footnote2
                .copyWith(color: colors.onSurfaceContainerVariant),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: SuiCircularProgressIndicator(size: 28)),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 180, maxHeight: 320),
              child: SuiTextField(
                controller: _controller,
                maxLines: 20,
                onChanged: (_) {
                  if (_invalid) setState(() => _invalid = false);
                },
              ),
            ),
          if (_invalid) ...[
            const SizedBox(height: 8),
            Text(
              s.serverJsonInvalid,
              style: context.suiTheme.textStyles.footnote2.copyWith(color: colors.error),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SuiButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(s.close, style: context.suiTheme.textStyles.button),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SuiButton(
                  onPressed: (_loading || _saving || _controller.text.trim().isEmpty) ? null : _save,
                  child: Text(s.saveAction, style: context.suiTheme.textStyles.button),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
