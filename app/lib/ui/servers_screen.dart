import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';
import '../qr_utils.dart';
import 'common.dart';
import 'config_transfer_dialog.dart';
import 'import_dialog.dart';
import 'motion.dart';
import 'subscription_card.dart';

class ServersTab extends StatefulWidget {
  const ServersTab({super.key, required this.app});
  final AppState app;

  @override
  State<ServersTab> createState() => _ServersTabState();
}

class _ServersTabState extends State<ServersTab> {
  final Set<String> _refreshing = {};
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String _category = 'all';

  AppState get app => widget.app;

  bool _matchesCategory(Server srv) {
    switch (_category) {
      case 'hysteria':
        return srv.protocol == 'HYSTERIA2' || srv.protocol == 'HYSTERIA';
      case 'vless-reality':
        return srv.protocol == 'VLESS' &&
            srv.security.toLowerCase() == 'reality';
      case 'vless-tls':
        return srv.protocol == 'VLESS' && srv.security.toLowerCase() == 'tls';
      case 'vless':
        return srv.protocol == 'VLESS';
      case 'vmess':
        return srv.protocol == 'VMESS';
      case 'trojan':
        return srv.protocol == 'TROJAN';
      case 'shadowsocks':
        return srv.protocol == 'SHADOWSOCKS';
      case 'socks':
        return srv.protocol == 'SOCKS';
      default:
        return true;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Server> _sortServers(List<Server> servers) {
    final list = List<Server>.from(servers);
    switch (app.settings.serverSort) {
      case 'name':
        list.sort(
          (a, b) => a.nameWithoutFlag.toLowerCase().compareTo(
            b.nameWithoutFlag.toLowerCase(),
          ),
        );
        break;
      case 'ping':
        list.sort((a, b) {
          final pa = app.pings[a.id]?.ok == true
              ? app.pings[a.id]!.millis
              : 0x7fffffffffffffff;
          final pb = app.pings[b.id]?.ok == true
              ? app.pings[b.id]!.millis
              : 0x7fffffffffffffff;
          final c = pa.compareTo(pb);
          if (c != 0) return c;
          return a.nameWithoutFlag.toLowerCase().compareTo(
            b.nameWithoutFlag.toLowerCase(),
          );
        });
        break;
    }
    return list;
  }

  bool _subMatches(Subscription sub, String q) {
    return sub.title.toLowerCase().contains(q) ||
        sub.description.toLowerCase().contains(q) ||
        sub.url.toLowerCase().contains(q);
  }

  bool _serverMatches(Server srv, String q) {
    return srv.name.toLowerCase().contains(q) ||
        srv.nameWithoutFlag.toLowerCase().contains(q) ||
        srv.address.toLowerCase().contains(q) ||
        srv.protocol.toLowerCase().contains(q) ||
        srv.displayName.toLowerCase().contains(q) ||
        srv.sni.toLowerCase().contains(q) ||
        srv.host.toLowerCase().contains(q) ||
        srv.rawUrl.toLowerCase().contains(q);
  }

  List<Server> _filteredServers(Subscription sub, String q, bool searching) {
    final subMatches = searching && _subMatches(sub, q);
    return [
      for (final srv in sub.servers)
        if (_matchesCategory(srv) &&
            (!searching || subMatches || _serverMatches(srv, q)))
          srv,
    ];
  }

  Future<void> _refresh(Subscription sub) async {
    if (sub.url.trim().isEmpty) return;
    setState(() => _refreshing.add(sub.id));
    try {
      await app.refreshSubscription(sub.id);
    } catch (_) {
      if (mounted) showToast(context, app.s.errorNetwork);
    } finally {
      if (mounted) setState(() => _refreshing.remove(sub.id));
    }
  }

  Future<void> _importText(String text) async {
    try {
      final result = await app.addText(text);
      if (mounted) showToast(context, importResultMessage(result, app.s));
    } catch (_) {
      if (mounted) showToast(context, app.s.errorNetwork);
    }
  }

  Future<void> _importFile() async {
    final text = await pickTextFile();
    if (!mounted) return;
    if (text == null) {
      showToast(context, app.s.configsFileReadFailed);
      return;
    }
    await _importText(text);
  }

  Future<void> _pickQrGallery() async {
    final text = await pickQrImage();
    if (!mounted) return;
    if (text == null || text.isEmpty) {
      showToast(context, app.s.qrImageNoCode);
      return;
    }
    await _importText(text);
  }

  void _editServer(Subscription sub, Server server) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Motion.of(const Duration(milliseconds: 240)),
        reverseTransitionDuration: Motion.of(const Duration(milliseconds: 200)),
        pageBuilder: (_, _, _) => ServerJsonEditorScreen(
          app: app,
          subscriptionId: sub.id,
          server: server,
          onSaved: () {
            if (mounted) showToast(context, app.s.serverJsonSaved);
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.04, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  void _onReorder(int oldIndex, int newIndex) {
    final subs = List<Subscription>.from(app.subscriptions);
    if (oldIndex < 0 || oldIndex >= subs.length) return;
    final moved = subs.removeAt(oldIndex);
    final target = newIndex.clamp(0, subs.length);
    subs.insert(target, moved);
    app.reorderSubscriptions(subs.map((sub) => sub.id).toList());
  }

  Widget _buildCard(
    BuildContext context,
    Subscription sub,
    List<Server> servers, {
    Widget? dragHandle,
    bool expand = false,
  }) {
    final s = app.s;
    return SubscriptionCard(
      subscription: sub,
      servers: servers,
      selected: sub.id == app.selectedSubscriptionId,
      pings: app.pings,
      providerPing: app.providerPings[sub.id],
      s: s,
      refreshing: _refreshing.contains(sub.id),
      dragHandle: dragHandle,
      initiallyExpanded: expand,
      onSelectServer: (srv) => app.selectServer(sub.id, srv.id),
      onPing: (srv) => app.pingServer(srv.id),
      onPingAll: () => app.pingAll(sub.id),
      onRefresh: () => _refresh(sub),
      onDeleteSubscription: () => app.removeSubscription(sub.id),
      onDeleteServer: (srv) => app.removeServer(sub.id, srv.id),
      onEditServer: (srv) => _editServer(sub, srv),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    OneBoxStrings s,
    int subCount,
    int totalServers, {
    bool showReorderHint = true,
  }) {
    final colors = context.suiColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SuiSectionTitle(
                text: s.allSubscriptions,
                icon: const SuiIcon(SuiIcons.folder, size: 14),
              ),
              SuiBadge(
                text: s.subscriptionsServersBadge(subCount, totalServers),
                color: colors.onSurfaceContainerVariant,
                background: colors.surfaceContainerHigh,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Expanded(
                child: _SecondaryAction(
                  icon: SuiIcons.activity,
                  label: s.pingAllServers,
                  onTap: () => app.pingAll(null),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SecondaryAction(
                  icon: SuiIcons.globe,
                  label: s.pingProviders,
                  onTap: () => app.pingProviders(),
                ),
              ),
            ],
          ),
        ),
        if (showReorderHint)
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 2, right: 2),
            child: Row(
              children: [
                SuiIcon(
                  SuiIcons.filter,
                  size: 13,
                  color: colors.onSurfaceContainerVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.reorderHint,
                    style: context.suiTheme.textStyles.footnote2.copyWith(
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryBar(BuildContext context, OneBoxStrings s) {
    final categories = [
      ('all', s.categoryAll),
      ('hysteria', 'Hysteria'),
      ('vless-reality', 'VLESS + Reality'),
      ('vless-tls', 'VLESS + TLS'),
      ('vless', 'VLESS'),
      ('vmess', 'VMess'),
      ('trojan', 'Trojan'),
      ('shadowsocks', 'Shadowsocks'),
      ('socks', 'SOCKS'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          for (final c in categories) ...[
            _CategoryChip(
              label: c.$2,
              selected: _category == c.$1,
              onTap: () => setState(() => _category = c.$1),
            ),
            if (c != categories.last) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, OneBoxStrings s) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 2),
        SuiButton(
          onPressed: () => showSubscriptionImportDialog(context, app),
          leading: const SuiIcon(SuiIcons.plus, size: 19),
          child: Text(
            s.addSubscriptionAction,
            style: context.suiTheme.textStyles.button,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SecondaryAction(
                icon: SuiIcons.file,
                label: s.fileAction,
                onTap: _importFile,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _SecondaryAction(
                icon: SuiIcons.camera,
                label: s.galleryQrAction,
                onTap: _pickQrGallery,
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = app.s;
    final allSubs = app.subscriptions;
    final totalServers = allSubs.fold<int>(
      0,
      (sum, sub) => sum + sub.servers.length,
    );

    if (allSubs.isEmpty) {
      return SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SuiCard(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: Column(
                children: [
                  SuiIconTile(
                    icon: const SuiIcon(SuiIcons.folder, size: 28),
                    tint: colors.onSurfaceContainerVariant,
                    background: colors.surfaceContainerHigh,
                    size: 60,
                    iconSize: 28,
                    corner: 18,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.noSubscriptions,
                    style: context.suiTheme.textStyles.headline1.copyWith(
                      color: colors.onSurfaceContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.noSubscriptionsHint,
                    textAlign: TextAlign.center,
                    style: context.suiTheme.textStyles.body2.copyWith(
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildFooter(context, s),
          ],
        ),
      );
    }

    final searching = _query.trim().isNotEmpty;
    final categoryFilter = _category != 'all';
    final filtering = searching || categoryFilter;
    final q = _query.trim().toLowerCase();
    final filtered = filtering
        ? [
            for (final sub in allSubs)
              if (_filteredServers(sub, q, searching).isNotEmpty)
                (sub, _sortServers(_filteredServers(sub, q, searching))),
          ]
        : const <(Subscription, List<Server>)>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 12),
          child: SuiTextField(
            controller: _search,
            placeholder: s.serversSearch,
            onChanged: (v) => setState(() => _query = v),
            leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: SuiIcon(
                SuiIcons.search,
                size: 20,
                color: colors.onSurfaceContainerVariant,
              ),
            ),
            trailing: _query.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                    icon: SuiIcon(
                      SuiIcons.close,
                      size: 20,
                      color: colors.onSurfaceContainerVariant,
                    ),
                  ),
          ),
        ),
        _buildCategoryBar(context, s),
        Expanded(
          child: filtering
              ? ListView(
                  padding: const EdgeInsets.only(bottom: 8),
                  children: [
                    _buildHeader(
                      context,
                      s,
                      allSubs.length,
                      totalServers,
                      showReorderHint: false,
                    ),
                    if (filtered.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            s.serversNoResults,
                            textAlign: TextAlign.center,
                            style: context.suiTheme.textStyles.body2.copyWith(
                              color: colors.onSurfaceContainerVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      for (final item in filtered)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _buildCard(
                            context,
                            item.$1,
                            item.$2,
                            expand: true,
                          ),
                        ),
                    const SizedBox(height: 14),
                    _buildFooter(context, s),
                  ],
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.only(bottom: 8),
                  buildDefaultDragHandles: false,
                  onReorderItem: _onReorder,
                  itemCount: allSubs.length,
                  header: _buildHeader(
                    context,
                    s,
                    allSubs.length,
                    totalServers,
                  ),
                  footer: _buildFooter(context, s),
                  itemBuilder: (context, index) {
                    final sub = allSubs[index];
                    return Padding(
                      key: ValueKey('sub-${sub.id}'),
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildCard(
                        context,
                        sub,
                        _sortServers(sub.servers),
                        dragHandle: _DragHandle(
                          index: index,
                          tooltip: s.reorderHint,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            maxLines: 1,
            style: context.suiTheme.textStyles.footnote1.copyWith(
              color: selected
                  ? colors.onPrimary
                  : colors.onSurfaceContainerVariant,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle({required this.index, required this.tooltip});
  final int index;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return ReorderableDragStartListener(
      index: index,
      child: Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Icon(
            Icons.drag_indicator,
            size: 20,
            color: colors.onSurfaceContainerVariant,
          ),
        ),
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SuiIcon(icon, size: 18, color: colors.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.footnote1.copyWith(
                    color: colors.primary,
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
