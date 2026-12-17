import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../theme.dart';
import 'status.dart';
import 'subscription_card.dart';

class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final selected = app.selectedSubscription;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          ConnectHero(app: app),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SuiSectionTitle(
                  text: s.subscriptionServers,
                  icon: const Icon(Icons.public, size: 14),
                ),
              ),
              SuiIconButton(
                onPressed: () => _openSubscriptions(context),
                tooltip: s.chooseSubscription,
                icon: Icon(Icons.folder_outlined, size: 22, color: context.suiColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (selected == null)
            _NoSubscriptionCard(
              hasSubscriptions: app.subscriptions.isNotEmpty,
              app: app,
              onOpenSubscriptions: () => _openSubscriptions(context),
            )
          else
            SubscriptionCard(
              key: ValueKey('connect-${selected.id}'),
              subscription: selected,
              servers: selected.selectedServer == null ? const [] : [selected.selectedServer!],
              selected: true,
              pings: app.pings,
              s: s,
              onSelectServer: (srv) => app.selectServer(selected.id, srv.id),
              onPing: (srv) => app.pingServer(srv.id),
              onPingAll: () => app.pingAll(selected.id),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _openSubscriptions(BuildContext context) {
    final callback = AppShellScope.maybeOf(context)?.openSubscriptions;
    callback?.call();
  }
}

/// Lets nested screens ask the shell to open the servers tab.
class AppShellScope extends InheritedWidget {
  const AppShellScope({
    super.key,
    required this.openSubscriptions,
    required super.child,
  });

  final VoidCallback openSubscriptions;

  static AppShellScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppShellScope>();

  @override
  bool updateShouldNotify(AppShellScope oldWidget) => false;
}

class ConnectHero extends StatelessWidget {
  const ConnectHero({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final s = app.s;
    final status = app.status;
    final tint = statusColor(status.state);
    final colors = context.suiColors;
    return SuiCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
              ),
              const SizedBox(width: 7),
              Text(
                statusTitle(status, s),
                style: context.suiTheme.textStyles.footnote1.copyWith(color: tint),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _BigConnectButton(app: app),
          const SizedBox(height: 18),
          Text(
            statusDescription(status, s),
            textAlign: TextAlign.center,
            style: context.suiTheme.textStyles.body2.copyWith(
              color: colors.onSurfaceContainerVariant,
            ),
          ),
          if (status.running) ...[
            const SizedBox(height: 18),
            _ConnectionStats(app: app),
          ],
          if (status.error) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.errorContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(Icons.warning_amber_rounded, size: 14, color: colors.error),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      status.message,
                      style: context.suiTheme.textStyles.footnote2.copyWith(
                        fontFamily: 'monospace',
                        color: colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BigConnectButton extends StatefulWidget {
  const _BigConnectButton({required this.app});
  final AppState app;

  @override
  State<_BigConnectButton> createState() => _BigConnectButtonState();
}

class _BigConnectButtonState extends State<_BigConnectButton> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
  );

  @override
  void initState() {
    super.initState();
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant _BigConnectButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final status = widget.app.status;
    if (status.running || status.starting) {
      if (!_pulse.isAnimating) _pulse.repeat();
    } else {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    final status = widget.app.status;
    final Color fill;
    if (status.running) {
      fill = runningColor;
    } else if (status.starting) {
      fill = startingColor;
    } else if (status.error) {
      fill = colors.error;
    } else {
      fill = colors.primary;
    }
    final contentColor = status.stopped ? colors.onPrimary : Colors.white;
    final label = status.running
        ? s.disconnect
        : status.starting
            ? s.starting
            : status.error
                ? s.retry
                : s.connect;
    final active = status.running || status.starting;

    return SizedBox(
      width: 252,
      height: 252,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (active)
            AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) {
                final p = _pulse.value;
                return Container(
                  width: 216 + 36 * p,
                  height: 216 + 36 * p,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      width: 2,
                      color: fill.withValues(alpha: (1 - p) * 0.35),
                    ),
                  ),
                );
              },
            ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: 216,
            height: 216,
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: status.starting
                    ? null
                    : () {
                        if (status.running) {
                          widget.app.disconnect();
                        } else {
                          widget.app.connect();
                        }
                      },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (status.starting)
                      SuiCircularProgressIndicator(
                        size: 38,
                        strokeWidth: 3,
                        fillColor: contentColor,
                        trackColor: Colors.transparent,
                      )
                    else
                      Icon(
                        status.running ? Icons.pause : Icons.play_arrow,
                        size: 38,
                        color: contentColor,
                      ),
                    const SizedBox(height: 12),
                    Text(
                      label,
                      style: context.suiTheme.textStyles.headline2.copyWith(color: contentColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionStats extends StatefulWidget {
  const _ConnectionStats({required this.app});
  final AppState app;

  @override
  State<_ConnectionStats> createState() => _ConnectionStatsState();
}

class _ConnectionStatsState extends State<_ConnectionStats> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(int millis) {
    final totalSeconds = millis ~/ 1000;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    if (hours > 0) return '$hours:${two(minutes)}:${two(seconds)}';
    return '${two(minutes)}:${two(seconds)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = widget.app.s;
    final since = widget.app.connectedSince;
    final elapsed = since == null
        ? 0
        : DateTime.now().difference(since).inMilliseconds.clamp(0, 1 << 62);
    final traffic = widget.app.traffic;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        children: [
          _StatItem(
            icon: Icons.timer_outlined,
            label: s.connectionTimeLabel,
            value: _formatDuration(elapsed),
            tint: colors.primary,
          ),
          _StatItem(
            icon: Icons.upload_outlined,
            label: s.trafficSentLabel,
            value: s.formatBytes(traffic.tx),
            tint: colors.primary,
          ),
          _StatItem(
            icon: Icons.download_outlined,
            label: s.trafficReceivedLabel,
            value: s.formatBytes(traffic.rx),
            tint: colors.primary,
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.icon, required this.label, required this.value, required this.tint});
  final IconData icon;
  final String label;
  final String value;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: tint),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.footnote2.copyWith(
                    color: colors.onSurfaceContainerVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            style: context.suiTheme.textStyles.footnote1.copyWith(
              color: colors.onSurfaceContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoSubscriptionCard extends StatelessWidget {
  const _NoSubscriptionCard({
    required this.hasSubscriptions,
    required this.app,
    required this.onOpenSubscriptions,
  });

  final bool hasSubscriptions;
  final AppState app;
  final VoidCallback onOpenSubscriptions;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final s = app.s;
    return SuiCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: SuiIconTile(
              icon: Icon(hasSubscriptions ? Icons.code : Icons.folder_outlined, size: 26),
              tint: hasSubscriptions ? colors.primary : colors.onSurfaceContainerVariant,
              background: hasSubscriptions
                  ? colors.primaryContainer
                  : colors.surfaceContainerHigh,
              size: 56,
              iconSize: 26,
              corner: 17,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasSubscriptions ? s.configMode : s.noSubscriptions,
            textAlign: TextAlign.center,
            style: context.suiTheme.textStyles.headline1.copyWith(
              color: colors.onSurfaceContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasSubscriptions ? s.configModeHint : s.noSubscriptionsHint,
            textAlign: TextAlign.center,
            style: context.suiTheme.textStyles.footnote2.copyWith(
              color: colors.onSurfaceContainerVariant,
            ),
          ),
          const SizedBox(height: 18),
          SuiButton(
            onPressed: onOpenSubscriptions,
            leading: Icon(hasSubscriptions ? Icons.folder_outlined : Icons.add, size: 19),
            child: Text(
              hasSubscriptions ? s.chooseSubscription : s.importAction,
              style: context.suiTheme.textStyles.button,
            ),
          ),
        ],
      ),
    );
  }
}
