import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../qr_utils.dart';
import '../theme.dart';
import 'bubbles.dart';
import 'common.dart';
import 'connect_screen.dart';
import 'desktop_sidebar.dart';
import 'network_ping_screens.dart';
import 'servers_screen.dart';
import 'settings_screens.dart';
import 'status.dart';
import 'subscriptions_screen.dart';
import 'motion.dart';

enum MainTab { main, servers, settings }

enum _Overlay {
  logs,
  ping,
  appearance,
  connection,
  advanced,
  routing,
  network,
  subscriptions,
  diagnostics,
  faq,
  about,
  licenses,
}

class OneBoxApp extends StatefulWidget {
  const OneBoxApp({super.key, required this.app});

  final AppState app;

  @override
  State<OneBoxApp> createState() => _OneBoxAppState();
}

class _OneBoxAppState extends State<OneBoxApp> {
  MainTab _tab = MainTab.main;
  bool _sidebarCollapsed = false;
  final List<_Overlay> _overlays = [];

  AppState get app => widget.app;

  void _open(_Overlay overlay) {
    setState(() => _overlays.add(overlay));
  }

  void _closeOverlay() {
    if (_overlays.isEmpty) return;
    setState(() => _overlays.removeLast());
  }

  void _openServers() {
    setState(() {
      _overlays.clear();
      _tab = MainTab.servers;
    });
  }

  Future<void> _shareLogs() async {
    try {
      final (text, entries) = await app.logsTail();
      final content = entries.isNotEmpty
          ? entries.map((e) => e.text).join('\n')
          : text;
      final now = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final name =
          'onebox-logs-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}.txt';
      if (Platform.isAndroid) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}${Platform.pathSeparator}$name');
        await file.writeAsString(content.isEmpty ? '\n' : content, flush: true);
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'text/plain')],
            subject: app.s.logsChooser,
            title: app.s.logsChooser,
          ),
        );
        return;
      }
      // Desktop: share_plus cannot attach files on Linux and is unreliable on
      // older Windows versions, so save the log through a file dialog.
      final ok = await saveTextFile(name, content.isEmpty ? '\n' : content);
      if (mounted) {
        showToast(context, ok ? app.s.logsSaved : app.s.logsSaveFailed);
      }
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          Platform.isAndroid ? app.s.errorNetwork : app.s.logsSaveFailed,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final s = app.s;
        final colors = context.suiColors;
        final overlay = _overlays.isEmpty ? null : _overlays.last;
        final stateTint = app.status.stopped
            ? colors.primary
            : statusColor(app.status.state);
        return AppShellScope(
          openSubscriptions: _openServers,
          child: PopScope(
            canPop: _overlays.isEmpty,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && _overlays.isNotEmpty) _closeOverlay();
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Scaffold(
                  backgroundColor: colors.background,
                  body: Builder(
                    builder: (context) {
                      final isDesktop = !Platform.isAndroid;
                      final topBar = SuiSmallTopAppBar(
                        title: '',
                        titleWidget: AnimatedSwitcher(
                          duration: Motion.of(
                            const Duration(milliseconds: 240),
                          ),
                          transitionBuilder: (child, animation) {
                            final curved = CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            );
                            return FadeTransition(
                              opacity: curved,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.35),
                                  end: Offset.zero,
                                ).animate(curved),
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            switch (_tab) {
                              MainTab.main => s.tabMain,
                              MainTab.servers => s.tabServer,
                              MainTab.settings => s.tabSettings,
                            },
                            key: ValueKey(_tab),
                            style: context.suiTheme.textStyles.headline2
                                .copyWith(
                                  color: context.suiColors.onBackground,
                                ),
                          ),
                        ),
                        navigationIcon: isDesktop
                            ? null
                            : Padding(
                                padding: const EdgeInsets.only(left: 16),
                                child: Text(
                                  'OneBox',
                                  style: context.suiTheme.textStyles.headline1
                                      .copyWith(
                                        color: context.suiColors.onBackground,
                                      ),
                                ),
                              ),
                        actions: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: StatusPill(status: app.status, s: s),
                        ),
                      );
                      final tabStack = _AnimatedTabStack(
                        index: _tab.index,
                        children: [
                          ConnectScreen(app: app),
                          ServersTab(app: app),
                          SettingsTab(
                            app: app,
                            onOpenAppearance: () => _open(_Overlay.appearance),
                            onOpenConnection: () => _open(_Overlay.connection),
                            onOpenAdvanced: () => _open(_Overlay.advanced),
                            onOpenRouting: () => _open(_Overlay.routing),
                            onOpenSubscriptions: () =>
                                _open(_Overlay.subscriptions),
                            onOpenDiagnostics: () =>
                                _open(_Overlay.diagnostics),
                            onOpenFaq: () => _open(_Overlay.faq),
                            onOpenAbout: () => _open(_Overlay.about),
                          ),
                        ],
                      );
                      final navItems = [
                        BubbleNavEntry(
                          icon: SuiIcons.home,
                          selectedIcon: SuiIcons.home,
                          label: s.tabMain,
                        ),
                        BubbleNavEntry(
                          icon: SuiIcons.globe,
                          selectedIcon: SuiIcons.globe,
                          label: s.tabServer,
                        ),
                        BubbleNavEntry(
                          icon: SuiIcons.settings,
                          selectedIcon: SuiIcons.settings,
                          label: s.tabSettings,
                        ),
                      ];
                      void selectTab(int index) =>
                          setState(() => _tab = MainTab.values[index]);
                      if (isDesktop) {
                        final collapsed = _sidebarCollapsed;
                        return Row(
                          children: [
                            DesktopSidebar(
                              items: navItems,
                              selectedIndex: _tab.index,
                              onSelected: selectTab,
                              collapsed: collapsed,
                              onToggle: () => setState(
                                () => _sidebarCollapsed = !_sidebarCollapsed,
                              ),
                              toggleTooltip: collapsed
                                  ? s.sidebarShow
                                  : s.sidebarHide,
                            ),
                            Expanded(
                              child: Column(
                                children: [
                                  topBar,
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 22,
                                      ),
                                      child: tabStack,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          topBar,
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                              ),
                              child: tabStack,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: colors.surfaceContainer,
                              border: Border(
                                top: BorderSide(color: colors.dividerLine),
                              ),
                            ),
                            child: SafeArea(
                              top: false,
                              child: BubbleNavigationBar(
                                selectedIndex: _tab.index,
                                tint: stateTint,
                                simplified: app.settings.simplifiedBottomBar,
                                onSelected: selectTab,
                                items: navItems,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                if (overlay != null)
                  Positioned.fill(
                    child: _OverlayScreen(
                      key: ValueKey(overlay),
                      overlay: overlay,
                      app: app,
                      onClose: _closeOverlay,
                      onOpen: _open,
                      onShareLogs: _shareLogs,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Keeps all tabs alive (like [IndexedStack]) while cross-fading and sliding
/// the active one in when the bottom bubble menu changes tab.
class _AnimatedTabStack extends StatelessWidget {
  const _AnimatedTabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          IgnorePointer(
            ignoring: i != index,
            child: ExcludeSemantics(
              excluding: i != index,
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: Motion.of(const Duration(milliseconds: 240)),
                curve: Curves.easeOut,
                child: AnimatedSlide(
                  offset: i == index ? Offset.zero : const Offset(0, 0.02),
                  duration: Motion.of(const Duration(milliseconds: 280)),
                  curve: Curves.easeOutCubic,
                  child: AnimatedScale(
                    scale: i == index ? 1 : 0.985,
                    duration: Motion.of(const Duration(milliseconds: 300)),
                    curve: Curves.easeOutCubic,
                    child: children[i],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _OverlayScreen extends StatelessWidget {
  const _OverlayScreen({
    super.key,
    required this.overlay,
    required this.app,
    required this.onClose,
    required this.onOpen,
    required this.onShareLogs,
  });

  final _Overlay overlay;
  final AppState app;
  final VoidCallback onClose;
  final ValueChanged<_Overlay> onOpen;
  final Future<void> Function() onShareLogs;

  @override
  Widget build(BuildContext context) {
    final child = switch (overlay) {
      _Overlay.logs => LogsScreen(app: app, onClose: onClose),
      _Overlay.ping => PingSettingsScreen(app: app, onClose: onClose),
      _Overlay.appearance => AppearanceSettingsScreen(
        app: app,
        onClose: onClose,
      ),
      _Overlay.connection => ConnectionSettingsScreen(
        app: app,
        onClose: onClose,
        onOpenPing: () => onOpen(_Overlay.ping),
        onOpenNetwork: () => onOpen(_Overlay.network),
        onOpenRouting: () => onOpen(_Overlay.routing),
      ),
      _Overlay.advanced => AdvancedSettingsScreen(app: app, onClose: onClose),
      _Overlay.routing => RoutingSettingsScreen(app: app, onClose: onClose),
      _Overlay.network => NetworkSettingsScreen(app: app, onClose: onClose),
      _Overlay.subscriptions => SubscriptionSettingsScreen(
        app: app,
        onClose: onClose,
      ),
      _Overlay.diagnostics => DiagnosticsSettingsScreen(
        app: app,
        onClose: onClose,
        onOpenLogs: () => onOpen(_Overlay.logs),
        onShareLogs: onShareLogs,
      ),
      _Overlay.faq => FaqScreen(app: app, onClose: onClose),
      _Overlay.about => AboutSettingsScreen(
        app: app,
        onClose: onClose,
        onOpenLicenses: () => onOpen(_Overlay.licenses),
      ),
      _Overlay.licenses => LicensesScreen(app: app, onClose: onClose),
    };
    return Material(color: context.suiColors.background, child: child);
  }
}
