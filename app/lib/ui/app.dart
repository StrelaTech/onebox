import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../core_client.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'common.dart';
import 'connect_screen.dart';
import 'network_ping_screens.dart';
import 'servers_screen.dart';
import 'settings_screens.dart';
import 'status.dart';
import 'subscriptions_screen.dart';

enum MainTab { main, servers, settings }

enum _Overlay { logs, ping, appearance, connection, advanced, network, subscriptions, diagnostics, about, licenses }

class OneBoxApp extends StatefulWidget {
  const OneBoxApp({super.key, required this.app});

  final AppState app;

  @override
  State<OneBoxApp> createState() => _OneBoxAppState();
}

class _OneBoxAppState extends State<OneBoxApp> {
  MainTab _tab = MainTab.main;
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
      final dir = await getTemporaryDirectory();
      final now = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final name =
          'onebox-logs-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}.txt';
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsString(content.isEmpty ? '\n' : content, flush: true);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'text/plain')],
        subject: app.s.logsChooser,
        title: app.s.logsChooser,
      ));
    } catch (_) {
      if (mounted) showToast(context, app.s.errorNetwork);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final s = app.s;
        final overlay = _overlays.isEmpty ? null : _overlays.last;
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
                  backgroundColor: context.suiColors.background,
                  body: Column(
                    children: [
                      SuiSmallTopAppBar(
                        title: switch (_tab) {
                          MainTab.main => s.tabMain,
                          MainTab.servers => s.tabServer,
                          MainTab.settings => s.tabSettings,
                        },
                        navigationIcon: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Text(
                            'OneBox',
                            style: context.suiTheme.textStyles.headline1
                                .copyWith(color: context.suiColors.onBackground),
                          ),
                        ),
                        actions: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: StatusPill(status: app.status, s: s),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 22),
                          child: IndexedStack(
                            index: _tab.index,
                            children: [
                              ConnectScreen(app: app),
                              ServersTab(app: app),
                              SingleChildScrollView(
                                child: SettingsTab(
                                  app: app,
                                  onOpenAppearance: () => _open(_Overlay.appearance),
                                  onOpenConnection: () => _open(_Overlay.connection),
                                  onOpenAdvanced: () => _open(_Overlay.advanced),
                                  onOpenSubscriptions: () => _open(_Overlay.subscriptions),
                                  onOpenDiagnostics: () => _open(_Overlay.diagnostics),
                                  onOpenAbout: () => _open(_Overlay.about),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      SuiNavigationBar(
                        children: [
                          SuiNavigationBarItem(
                            selected: _tab == MainTab.main,
                            onTap: () => setState(() => _tab = MainTab.main),
                            icon: const SuiIcon(SuiIcons.home),
                            selectedIcon: const SuiIcon(SuiIcons.home, filled: true),
                            label: s.tabMain,
                          ),
                          SuiNavigationBarItem(
                            selected: _tab == MainTab.servers,
                            onTap: () => setState(() => _tab = MainTab.servers),
                            icon: const SuiIcon(SuiIcons.globe),
                            selectedIcon: const SuiIcon(SuiIcons.globe, filled: true),
                            label: s.tabServer,
                          ),
                          SuiNavigationBarItem(
                            selected: _tab == MainTab.settings,
                            onTap: () => setState(() => _tab = MainTab.settings),
                            icon: const SuiIcon(SuiIcons.settings),
                            selectedIcon: const SuiIcon(SuiIcons.settings, filled: true),
                            label: s.tabSettings,
                          ),
                        ],
                      ),
                    ],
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
      _Overlay.appearance => AppearanceSettingsScreen(app: app, onClose: onClose),
      _Overlay.connection => ConnectionSettingsScreen(
          app: app,
          onClose: onClose,
          onOpenPing: () => onOpen(_Overlay.ping),
          onOpenNetwork: () => onOpen(_Overlay.network),
        ),
      _Overlay.advanced => AdvancedSettingsScreen(app: app, onClose: onClose),
      _Overlay.network => NetworkSettingsScreen(app: app, onClose: onClose),
      _Overlay.subscriptions => SubscriptionSettingsScreen(app: app, onClose: onClose),
      _Overlay.diagnostics => DiagnosticsSettingsScreen(
          app: app,
          onClose: onClose,
          onOpenLogs: () => onOpen(_Overlay.logs),
          onShareLogs: onShareLogs,
        ),
      _Overlay.about => AboutSettingsScreen(
          app: app,
          onClose: onClose,
          onOpenLicenses: () => onOpen(_Overlay.licenses),
        ),
      _Overlay.licenses => LicensesScreen(app: app, onClose: onClose),
    };
    return Material(
      color: context.suiColors.background,
      child: child,
    );
  }
}

/// Root widget: starts the Go core, then shows the shell.
class OneBoxRoot extends StatefulWidget {
  const OneBoxRoot({super.key});

  @override
  State<OneBoxRoot> createState() => _OneBoxRootState();
}

class _OneBoxRootState extends State<OneBoxRoot> {
  late final AppState _app = AppState(CoreClient());

  @override
  void initState() {
    super.initState();
    _app.init().catchError((Object e) {
      if (mounted) {
        setState(() => _app.fatalError = '$e');
      }
    });
  }

  @override
  void dispose() {
    _app.dispose();
    final keepCore = Platform.isAndroid &&
        (_app.status.running ||
            _app.status.starting ||
            _app.killSwitchActive ||
            _app.settings.killSwitch);
    unawaited(_app.client.shutdown(stopAndroidCore: !keepCore));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _app,
      builder: (context, _) {
        final settings = _app.settings;
        final systemDark =
            WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
        final theme = settings.theme;
        final language = AppLanguage.fromCode(settings.language);
        final resolvedLang = AppLanguage.resolve(
          language,
          WidgetsBinding.instance.platformDispatcher.locale.languageCode,
        );
        final dark = isDarkTheme(theme, systemDark);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'OneBox',
          locale: Locale(resolvedLang.code),
          supportedLocales: const [Locale('ru'), Locale('en'), Locale('fa'), Locale('zh')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: resolveColors(theme, systemDark).background,
          ),
          builder: (context, child) => OneBoxTheme(
            theme: theme,
            language: language,
            fontScale: settings.fontScale,
            systemDark: systemDark,
            child: child ?? const SizedBox.shrink(),
          ),
          home: _buildHome(),
        );
      },
    );
  }

  Widget _buildHome() {
    final s = _app.s;
    if (_app.fatalError != null) {
      return _BootstrapMessage(
        title: 'OneBox',
        message: '${s.statusErrorTitle}: ${_app.fatalError}',
        actionLabel: s.retry,
        onAction: () {
          setState(() => _app.fatalError = null);
          _app.init().catchError((Object e) {
            if (mounted) setState(() => _app.fatalError = '$e');
          });
        },
      );
    }
    if (!_app.ready) {
      return _BootstrapMessage(
        title: 'OneBox',
        message: s.starting,
        loading: true,
      );
    }
    return OneBoxApp(app: _app);
  }
}

class _BootstrapMessage extends StatelessWidget {
  const _BootstrapMessage({
    required this.title,
    required this.message,
    this.loading = false,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final bool loading;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Scaffold(
      backgroundColor: colors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: context.suiTheme.textStyles.headline1
                    .copyWith(color: colors.onBackground),
              ),
              const SizedBox(height: 16),
              if (loading) ...[
                SuiCircularProgressIndicator(
                  size: 28,
                  strokeWidth: 2.5,
                  fillColor: colors.primary,
                  trackColor: colors.surfaceContainerHigh,
                ),
                const SizedBox(height: 14),
              ],
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.suiTheme.textStyles.body2
                    .copyWith(color: colors.onBackgroundVariant),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                SuiButton(
                  onPressed: onAction,
                  child: Text(actionLabel!, style: context.suiTheme.textStyles.button),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
