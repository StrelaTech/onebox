import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../models.dart';
import 'server_row.dart';
import 'motion.dart';

class SubscriptionCard extends StatefulWidget {
  const SubscriptionCard({
    super.key,
    required this.subscription,
    required this.servers,
    required this.selected,
    required this.pings,
    required this.s,
    required this.onSelectServer,
    required this.onPing,
    this.onPingAll,
    this.onRefresh,
    this.refreshing = false,
    this.onDeleteSubscription,
    this.onDeleteServer,
    this.onEditServer,
    this.dragHandle,
    this.providerPing,
    this.initiallyExpanded = false,
  });

  final Subscription subscription;
  final List<Server> servers;
  final bool selected;
  final Map<String, PingState> pings;
  final OneBoxStrings s;
  final ValueChanged<Server> onSelectServer;
  final ValueChanged<Server> onPing;
  final VoidCallback? onPingAll;
  final VoidCallback? onRefresh;
  final bool refreshing;
  final VoidCallback? onDeleteSubscription;
  final ValueChanged<Server>? onDeleteServer;
  final ValueChanged<Server>? onEditServer;
  final Widget? dragHandle;
  final PingState? providerPing;
  final bool initiallyExpanded;

  @override
  State<SubscriptionCard> createState() => _SubscriptionCardState();
}

class _SubscriptionCardState extends State<SubscriptionCard> {
  late bool _expanded = widget.selected || widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.s;
    final sub = widget.subscription;
    final pingingAll = sub.servers.any((srv) => widget.pings[srv.id]?.inProgress == true);
    final expired = sub.expireAtMillis != null &&
        sub.expireAtMillis! < DateTime.now().millisecondsSinceEpoch;
    final used = sub.usedBytes;
    final limit = (sub.trafficLimitBytes != null && sub.trafficLimitBytes! > 0)
        ? sub.trafficLimitBytes
        : null;

    return AnimatedContainer(
      duration: Motion.of(const Duration(milliseconds: 240)),
      decoration: BoxDecoration(
        color: widget.selected ? colors.secondaryContainer : colors.surfaceContainer,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: widget.selected ? colors.primary : Colors.transparent),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            sub.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.suiTheme.textStyles.headline1.copyWith(
                              color: colors.onSurfaceContainer,
                            ),
                          ),
                        ),
                        if (widget.selected) ...[
                          const SizedBox(width: 7),
                          SuiBadge(text: s.active),
                        ],
                        if (widget.providerPing != null) ...[
                          const SizedBox(width: 7),
                          _ProviderPingBadge(ping: widget.providerPing!, tooltip: s.providerPingTooltip),
                        ],
                        const Spacer(),
                        if (widget.dragHandle != null) widget.dragHandle!,
                        const SizedBox(width: 4),
                        AnimatedRotation(
                          turns: _expanded ? 0.5 : 0,
                          duration: Motion.of(const Duration(milliseconds: 260)),
                          curve: Curves.easeOutBack,
                          child: SuiIcon(SuiIcons.arrowDown,
                            size: 16,
                            color: colors.onSurfaceContainerVariant,
                          ),
                        ),
                      ],
                    ),
                    if (sub.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        sub.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: context.suiTheme.textStyles.footnote2.copyWith(
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                    ],
                    if (sub.supportUrl.trim().isNotEmpty ||
                        sub.webPageUrl.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (sub.supportUrl.trim().isNotEmpty)
                            _LinkButton(
                              icon: SuiIcons.chat,
                              label: s.support,
                              onTap: () => _openExternal(sub.supportUrl),
                            ),
                          if (sub.webPageUrl.trim().isNotEmpty)
                            _LinkButton(
                              icon: SuiIcons.globe,
                              label: s.website,
                              onTap: () => _openExternal(sub.webPageUrl),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sub.expireAtMillis != null
                                ? s.expiresLeft(sub.expireAtMillis!)
                                : s.noExpiry,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.suiTheme.textStyles.footnote2.copyWith(
                              color: expired ? colors.error : colors.onSurfaceContainerVariant,
                            ),
                          ),
                        ),
                        if (widget.onPingAll != null && !sub.isJson && widget.servers.isNotEmpty)
                          _PingAllButton(
                            inProgress: pingingAll,
                            tooltip: s.pingAll,
                            onTap: widget.onPingAll!,
                          ),
                        if (widget.onRefresh != null && sub.url.trim().isNotEmpty)
                          SuiIconButton(
                            onPressed: widget.refreshing ? null : widget.onRefresh,
                            tooltip: s.refreshSubscription,
                            icon: widget.refreshing
                                ? const SuiCircularProgressIndicator(size: 18, strokeWidth: 1.8)
                                : SuiIcon(SuiIcons.refresh, size: 20, color: colors.primary),
                          ),
                        if (widget.onDeleteSubscription != null)
                          SuiIconButton(
                            onPressed: widget.onDeleteSubscription,
                            tooltip: s.deleteSubscription(sub.title),
                            icon: SuiIcon(SuiIcons.trash,
                              size: 20,
                              color: colors.onSurfaceContainerVariant,
                            ),
                          ),
                      ],
                    ),
                    if (used != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        limit != null
                            ? s.trafficUsed(s.formatBytes(used), s.formatBytes(limit))
                            : s.trafficUsedNoLimit(s.formatBytes(used)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.suiTheme.textStyles.footnote2.copyWith(
                          color: colors.onSurfaceContainerVariant,
                        ),
                      ),
                      if (limit != null) ...[
                        const SizedBox(height: 6),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: (used / limit).clamp(0.0, 1.0)),
                          duration: Motion.of(const Duration(milliseconds: 600)),
                          builder: (context, value, _) => SuiLinearProgressIndicator(value: value),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: Motion.of(const Duration(milliseconds: 220)),
              curve: Curves.easeOut,
              child: !_expanded
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _buildServers(context, colors, s),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServers(BuildContext context, SuiColorScheme colors, OneBoxStrings s) {
    final sub = widget.subscription;
    final servers = widget.servers;
    if (sub.isJson && servers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(left: 2, top: 2),
        child: Text(s.configMode,
            style: context.suiTheme.textStyles.footnote2
                .copyWith(color: colors.onSurfaceContainerVariant)),
      );
    }
    if (servers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(left: 2, top: 2),
        child: Text(s.noServersInSubscription,
            style: context.suiTheme.textStyles.footnote2
                .copyWith(color: colors.onSurfaceContainerVariant)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < servers.length; i++) ...[
          if (i > 0) const SizedBox(height: 7),
          ServerRow(
            server: servers[i],
            selected: widget.selected && servers[i].id == sub.selectedServer?.id,
            ping: widget.pings[servers[i].id],
            s: s,
            onSelect: () => widget.onSelectServer(servers[i]),
            onPing: () => widget.onPing(servers[i]),
            onEdit: widget.onEditServer == null
                ? null
                : () => widget.onEditServer!(servers[i]),
            onDelete: widget.onDeleteServer == null
                ? null
                : () => widget.onDeleteServer!(servers[i]),
          ),
        ],
      ],
    );
  }
}

class _PingAllButton extends StatelessWidget {
  const _PingAllButton({required this.inProgress, required this.onTap, required this.tooltip});
  final bool inProgress;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(9),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: inProgress ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: inProgress
                ? const SuiCircularProgressIndicator(size: 14, strokeWidth: 1.8)
                : SuiIcon(SuiIcons.activity, size: 16, color: colors.primary),
          ),
        ),
      ),
    );
  }
}


extension on _SubscriptionCardState {
  Future<void> _openExternal(String raw) async {
    var url = raw.trim();
    if (url.isEmpty) return;
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(url)) {
      url = 'https://$url';
    }
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({required this.icon, required this.label, required this.onTap});
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SuiIcon(icon, size: 14, color: colors.primary),
              const SizedBox(width: 6),
              Text(
                label,
                style: context.suiTheme.textStyles.footnote2.copyWith(color: colors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProviderPingBadge extends StatelessWidget {
  const _ProviderPingBadge({required this.ping, required this.tooltip});
  final PingState ping;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final Widget content;
    if (ping.inProgress) {
      content = SuiCircularProgressIndicator(
        size: 10,
        strokeWidth: 1.5,
        fillColor: colors.onSurfaceContainerVariant,
      );
    } else if (ping.ok) {
      content = Text(
        '${ping.millis} ms',
        style: context.suiTheme.textStyles.footnote2.copyWith(color: colors.primary),
      );
    } else {
      content = SuiIcon(SuiIcons.alert, size: 12, color: colors.error);
    }
    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(8),
        ),
        child: content,
      ),
    );
  }
}
