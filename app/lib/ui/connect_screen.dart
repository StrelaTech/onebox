import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import 'connect_hero.dart';
import 'subscription_card.dart';
import 'motion.dart';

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
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: Motion.of(const Duration(milliseconds: 560)),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 18 * (1 - value)),
                child: child,
              ),
            ),
            child: ConnectHero(app: app),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: SuiSectionTitle(
                  text: s.subscriptionServers,
                  icon: const SuiIcon(SuiIcons.globe, size: 14),
                ),
              ),
              SuiIconButton(
                onPressed: () => _openSubscriptions(context),
                tooltip: s.chooseSubscription,
                icon: SuiIcon(
                  SuiIcons.folder,
                  size: 22,
                  color: context.suiColors.primary,
                ),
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
              servers: selected.selectedServer == null
                  ? const []
                  : [selected.selectedServer!],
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
              icon: SuiIcon(
                hasSubscriptions ? SuiIcons.code : SuiIcons.folder,
                size: 26,
              ),
              tint: hasSubscriptions
                  ? colors.primary
                  : colors.onSurfaceContainerVariant,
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
            leading: SuiIcon(
              hasSubscriptions ? SuiIcons.folder : SuiIcons.plus,
              size: 19,
            ),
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
