import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../../app_state.dart';
import '../../models.dart';

// ── Logs console ───────────────────────────────────────────────────────────

class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key, required this.app, required this.onClose});
  final AppState app;
  final VoidCallback onClose;

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  Timer? _timer;
  final _scroll = ScrollController();
  final _search = TextEditingController();
  List<LogEntry> _entries = [];
  String _query = '';
  Set<String> _severities = {'D', 'I', 'W', 'E'};
  bool _autoFollow = true;

  static const _all = {'D', 'I', 'W', 'E'};

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(milliseconds: 700), (_) => _load());
  }

  Future<void> _load() async {
    try {
      final (_, entries) = await widget.app.logsTail();
      if (!mounted) return;
      if (entries.length != _entries.length ||
          (entries.isNotEmpty && _entries.isNotEmpty && entries.last.text != _entries.last.text)) {
        setState(() => _entries = entries);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  List<LogEntry> get _filtered {
    return _entries.where((e) {
      final sev = e.severity;
      final levelOk = sev == null
          ? (_severities.length == _all.length && _severities.containsAll(_all))
          : _severities.contains(sev);
      final q = _query.trim().toLowerCase();
      return levelOk && (q.isEmpty || e.text.toLowerCase().contains(q));
    }).toList();
  }

  Color _entryColor(LogEntry e, SuiColorScheme colors) {
    switch (e.severity) {
      case 'E':
        return colors.error;
      case 'W':
        return colors.warning;
      case 'D':
      case null:
        return colors.onSurfaceContainerVariant;
      default:
        return colors.onSurfaceContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    final lines = _filtered;
    return ColoredBox(
      color: colors.background,
      child: Column(
        children: [
          SuiSmallTopAppBar(
            title: s.logsConsole,
            navigationIcon: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: SuiIconButton(
                onPressed: widget.onClose,
                icon: const SuiIcon(SuiIcons.close, size: 20),
              ),
            ),
            actions: SuiIconButton(
              onPressed: () async {
                await widget.app.clearLogs();
                await _load();
              },
              icon: SuiIcon(SuiIcons.trash, size: 20, color: colors.onSurfaceContainer),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SuiTextField(
              controller: _search,
              placeholder: s.logsSearch,
              onChanged: (v) => setState(() => _query = v),
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: SuiIcon(SuiIcons.search, size: 20, color: colors.onSurfaceContainerVariant),
              ),
              trailing: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                      icon: SuiIcon(SuiIcons.close, size: 20, color: colors.onSurfaceContainerVariant),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                _LevelChip(
                  label: s.logsFilterAll,
                  selected: _severities.length == _all.length && _severities.containsAll(_all),
                  onTap: () => setState(() => _severities = {..._all}),
                ),
                for (final sev in ['D', 'I', 'W', 'E']) ...[
                  const SizedBox(width: 8),
                  _LevelChip(
                    label: sev,
                    selected: _severities.contains(sev),
                    onTap: () => setState(() {
                      if (_severities.contains(sev)) {
                        _severities.remove(sev);
                      } else {
                        _severities.add(sev);
                      }
                    }),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: SuiCard(
                      padding: const EdgeInsets.all(14),
                      child: _entries.isEmpty
                          ? Center(
                              child: Text(
                                s.logsConsoleEmpty,
                                textAlign: TextAlign.center,
                                style: context.suiTheme.textStyles.body2
                                    .copyWith(color: colors.onSurfaceContainerVariant),
                              ),
                            )
                          : lines.isEmpty
                              ? Center(
                                  child: Text(
                                    s.logsNoMatches,
                                    textAlign: TextAlign.center,
                                    style: context.suiTheme.textStyles.body2
                                        .copyWith(color: colors.onSurfaceContainerVariant),
                                  ),
                                )
                              : NotificationListener<ScrollNotification>(
                                  onNotification: (n) {
                                    if (n is UserScrollNotification) {
                                      final atEnd =
                                          !_scroll.hasClients || _scroll.position.pixels >= _scroll.position.maxScrollExtent - 24;
                                      if (_autoFollow != atEnd) setState(() => _autoFollow = atEnd);
                                    }
                                    return false;
                                  },
                                  child: ListView.builder(
                                    controller: _scroll,
                                    itemCount: lines.length,
                                    itemBuilder: (context, i) => Text(
                                      lines[i].text,
                                      style: context.suiTheme.textStyles.footnote2.copyWith(
                                        fontFamily: 'monospace',
                                        color: _entryColor(lines[i], colors),
                                      ),
                                    ),
                                  ),
                                ),
                    ),
                  ),
                  if (lines.isNotEmpty && !_autoFollow)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Material(
                        color: colors.surfaceContainerHigh,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            setState(() => _autoFollow = true);
                            if (_scroll.hasClients) {
                              _scroll.jumpTo(_scroll.position.maxScrollExtent);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: SuiIcon(SuiIcons.arrowDown,
                              size: 20,
                              color: colors.onSurfaceContainer,
                            ),
                          ),
                        ),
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

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: context.suiTheme.textStyles.footnote1.copyWith(
              color: selected ? colors.onPrimary : colors.onSurfaceContainer,
            ),
          ),
        ),
      ),
    );
  }
}
