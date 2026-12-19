import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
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

  AppState get app => widget.app;

  List<Server> _sortServers(List<Server> servers) {
    final list = List<Server>.from(servers);
    switch (app.settings.serverSort) {
      case 'name':
        list.sort((a, b) => a.nameWithoutFlag.toLowerCase().compareTo(b.nameWithoutFlag.toLowerCase()));
        break;
      case 'ping':
        list.sort((a, b) {
          final pa = app.pings[a.id]?.ok == true ? app.pings[a.id]!.millis : 0x7fffffffffffffff;
          final pb = app.pings[b.id]?.ok == true ? app.pings[b.id]!.millis : 0x7fffffffffffffff;
          final c = pa.compareTo(pb);
          if (c != 0) return c;
          return a.nameWithoutFlag.toLowerCase().compareTo(b.nameWithoutFlag.toLowerCase());
        });
        break;
    }
    return list;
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
        pageBuilder: (_, __, ___) => ServerJsonEditorScreen(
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

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = app.s;
    final subs = app.subscriptions;
    final totalServers = subs.fold<int>(0, (sum, sub) => sum + sub.servers.length);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (subs.isEmpty)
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
                    style: context.suiTheme.textStyles.headline1
                        .copyWith(color: colors.onSurfaceContainer),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.noSubscriptionsHint,
                    textAlign: TextAlign.center,
                    style: context.suiTheme.textStyles.body2
                        .copyWith(color: colors.onSurfaceContainerVariant),
                  ),
                ],
              ),
            )
          else ...[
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
                    text: s.subscriptionsServersBadge(subs.length, totalServers),
                    color: colors.onSurfaceContainerVariant,
                    background: colors.surfaceContainerHigh,
                  ),
                ],
              ),
            ),
            for (var i = 0; i < subs.length; i++) ...[
              if (i > 0) const SizedBox(height: 14),
              SubscriptionCard(
                key: ValueKey('sub-${subs[i].id}'),
                subscription: subs[i],
                servers: _sortServers(subs[i].servers),
                selected: subs[i].id == app.selectedSubscriptionId,
                pings: app.pings,
                s: s,
                refreshing: _refreshing.contains(subs[i].id),
                onSelectServer: (srv) => app.selectServer(subs[i].id, srv.id),
                onPing: (srv) => app.pingServer(srv.id),
                onPingAll: () => app.pingAll(subs[i].id),
                onRefresh: () => _refresh(subs[i]),
                onDeleteSubscription: () => app.removeSubscription(subs[i].id),
                onDeleteServer: (srv) => app.removeServer(subs[i].id, srv.id),
                onEditServer: (srv) => _editServer(subs[i], srv),
              ),
            ],
          ],
          const SizedBox(height: 16),
          SuiButton(
            onPressed: () => showSubscriptionImportDialog(context, app),
            leading: const SuiIcon(SuiIcons.plus, size: 19),
            child: Text(s.addSubscriptionAction, style: context.suiTheme.textStyles.button),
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
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({required this.icon, required this.label, required this.onTap});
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
                  style: context.suiTheme.textStyles.footnote1.copyWith(color: colors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
