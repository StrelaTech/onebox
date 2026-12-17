import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';
import '../qr_utils.dart';
import 'import_dialog.dart';

class _ExportItem {
  _ExportItem({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.toJson,
  });
  final String key;
  final String title;
  final String subtitle;
  final Map<String, dynamic>? Function() toJson;
}

List<_ExportItem> _buildItems(List<Subscription> subs) {
  final items = <_ExportItem>[];
  for (final sub in subs) {
    for (final server in sub.servers) {
      items.add(_ExportItem(
        key: 's:${server.id}',
        title: server.nameWithoutFlag.trim().isEmpty ? server.endpoint : server.nameWithoutFlag,
        subtitle: '${sub.title} · ${server.displayName}',
        toJson: () => _serverExportObject(server),
      ));
    }
    if (sub.json.trim().isNotEmpty) {
      items.add(_ExportItem(
        key: 'j:${sub.id}',
        title: sub.title,
        subtitle: '${sub.title} · JSON',
        toJson: () {
          try {
            final decoded = jsonDecode(sub.json);
            return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
          } catch (_) {
            return null;
          }
        },
      ));
    }
  }
  return items;
}

Map<String, dynamic> _serverExportObject(Server s) {
  if (s.json.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(s.json);
      if (decoded is Map) {
        final m = Map<String, dynamic>.from(decoded);
        if (s.name.isNotEmpty && !m.containsKey('remarks') && !m.containsKey('name')) {
          m['remarks'] = s.name;
        }
        return m;
      }
    } catch (_) {}
  }
  return {
    'name': s.name,
    'protocol': s.protocol,
    'address': s.address,
    'port': s.port,
    'credential': s.credential,
    'extra': s.extra,
    'network': s.network,
    'security': s.security,
    'sni': s.sni,
    'alpn': s.alpn,
    'fingerprint': s.fingerprint,
    'publicKey': s.publicKey,
    'shortId': s.shortId,
    'spiderX': s.spiderX,
    'path': s.path,
    'host': s.host,
    'serviceName': s.serviceName,
    'obfsPassword': s.obfsPassword,
    'allowInsecure': s.allowInsecure,
    'rawUrl': s.rawUrl,
    'flag': s.flag,
  };
}

class ConfigTransferDialog extends StatefulWidget {
  const ConfigTransferDialog({super.key, required this.app});
  final AppState app;

  @override
  State<ConfigTransferDialog> createState() => _ConfigTransferDialogState();
}

class _ConfigTransferDialogState extends State<ConfigTransferDialog> {
  late List<_ExportItem> _items;
  late Set<String> _selected;
  bool _loading = false;
  String? _message;
  bool _messageError = false;

  @override
  void initState() {
    super.initState();
    _items = _buildItems(widget.app.subscriptions);
    _selected = _items.map((e) => e.key).toSet();
  }

  bool get _allSelected => _items.isNotEmpty && _selected.length == _items.length;

  Future<void> _importFile() async {
    final text = await pickTextFile();
    if (!mounted) return;
    if (text == null || text.trim().isEmpty) {
      setState(() {
        _message = widget.app.s.configsFileReadFailed;
        _messageError = true;
      });
      return;
    }
    setState(() {
      _loading = true;
      _message = null;
    });
    ImportResult? result;
    try {
      result = await widget.app.addText(text);
    } catch (_) {
      result = null;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (result == null) {
        _message = widget.app.s.configsImportFailed;
        _messageError = true;
      } else {
        _message = importResultMessage(result, widget.app.s);
        _messageError = !result.ok;
      }
    });
  }

  Future<void> _export() async {
    final chosen = _items.where((e) => _selected.contains(e.key)).toList();
    final objects = <Map<String, dynamic>>[];
    for (final item in chosen) {
      final obj = item.toJson();
      if (obj != null) objects.add(obj);
    }
    if (objects.isEmpty) {
      setState(() {
        _message = widget.app.s.configsNothingSelected;
        _messageError = true;
      });
      return;
    }
    final text = const JsonEncoder.withIndent('  ').convert(objects);
    final ok = await saveTextFile('onebox-configs.json', text);
    if (!mounted) return;
    setState(() {
      _message = ok ? widget.app.s.configsExported(objects.length) : widget.app.s.configsExportFailed;
      _messageError = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    return SuiDialog(
      title: s.importConfigs,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            s.configsDialogHint,
            style: context.suiTheme.textStyles.footnote2
                .copyWith(color: colors.onSurfaceContainerVariant),
          ),
          if (_items.isEmpty) ...[
            const SizedBox(height: 12),
            Text(
              s.configsNoServers,
              style: context.suiTheme.textStyles.footnote2
                  .copyWith(color: colors.onSurfaceContainerVariant),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_selected.length} / ${_items.length}',
                  style: context.suiTheme.textStyles.footnote2
                      .copyWith(color: colors.onSurfaceContainerVariant),
                ),
                Material(
                  color: colors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(9),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() {
                      _selected = _allSelected
                          ? <String>{}
                          : _items.map((e) => e.key).toSet();
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      child: Text(
                        _allSelected ? s.deselectAll : s.selectAll,
                        style: context.suiTheme.textStyles.footnote2
                            .copyWith(color: colors.primary),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    for (var i = 0; i < _items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 7),
                      _ConfigItemRow(
                        item: _items[i],
                        selected: _selected.contains(_items[i].key),
                        onToggle: () => setState(() {
                          if (_selected.contains(_items[i].key)) {
                            _selected.remove(_items[i].key);
                          } else {
                            _selected.add(_items[i].key);
                          }
                        }),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (_message != null) ...[
            const SizedBox(height: 10),
            Text(
              _message!,
              style: context.suiTheme.textStyles.footnote2
                  .copyWith(color: _messageError ? colors.error : colors.primary),
            ),
          ],
          if (_loading) ...[
            const SizedBox(height: 10),
            const SuiInfiniteProgressIndicator(),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SuiButton(
                  onPressed: _loading ? null : _importFile,
                  leading: const Icon(Icons.insert_drive_file_outlined, size: 17),
                  child: Text(
                    s.importFromFileAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.suiTheme.textStyles.button,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SuiButton(
                  onPressed: (_loading || _selected.isEmpty) ? null : _export,
                  leading: const Icon(Icons.download, size: 17),
                  child: Text(
                    s.exportConfigsAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.suiTheme.textStyles.button,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ConfigItemRow extends StatelessWidget {
  const _ConfigItemRow({required this.item, required this.selected, required this.onToggle});
  final _ExportItem item;
  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: selected ? colors.primaryContainer : colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check : Icons.code,
                size: 17,
                color: selected ? colors.primary : colors.onSurfaceContainerVariant,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.suiTheme.textStyles.headline2
                          .copyWith(color: colors.onSurfaceContainer),
                    ),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.suiTheme.textStyles.footnote2
                          .copyWith(color: colors.onSurfaceContainerVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
