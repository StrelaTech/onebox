import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../models.dart';
import '../qr_utils.dart';
import 'import_messages.dart';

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
                  leading: const SuiIcon(SuiIcons.file, size: 17),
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
                  leading: const SuiIcon(SuiIcons.download, size: 17),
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
              SuiIcon(
                selected ? SuiIcons.check : SuiIcons.code,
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
