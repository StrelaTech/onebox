import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';
import 'common.dart';

class ServerJsonEditorScreen extends StatefulWidget {
  const ServerJsonEditorScreen({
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
  State<ServerJsonEditorScreen> createState() => _ServerJsonEditorScreenState();
}

class _ServerJsonEditorScreenState extends State<ServerJsonEditorScreen> {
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
    return SettingsScaffold(
      title: s.serverJsonTitle(name),
      onClose: () => Navigator.of(context).maybePop(),
      scroll: false,
      horizontalPadding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.serverJsonHint,
                    style: context.suiTheme.textStyles.footnote2
                        .copyWith(color: colors.onSurfaceContainerVariant),
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60),
                      child: Center(child: SuiCircularProgressIndicator(size: 28)),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 320),
                      child: SuiTextField(
                        controller: _controller,
                        maxLines: 30,
                        onChanged: (_) {
                          if (_invalid) setState(() => _invalid = false);
                        },
                      ),
                    ),
                  if (_invalid) ...[
                    const SizedBox(height: 8),
                    Text(
                      s.serverJsonInvalid,
                      style: context.suiTheme.textStyles.footnote2
                          .copyWith(color: colors.error),
                    ),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Row(
                children: [
                  Expanded(
                    child: SuiButton(
                      variant: SuiButtonVariant.secondary,
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: Text(s.close, style: context.suiTheme.textStyles.button),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SuiButton(
                      onPressed: (_loading || _saving || _controller.text.trim().isEmpty)
                          ? null
                          : _save,
                      child: Text(s.saveAction, style: context.suiTheme.textStyles.button),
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
