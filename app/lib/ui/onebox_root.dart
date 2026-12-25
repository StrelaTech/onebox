import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../core_client.dart';
import '../l10n/strings.dart';
import '../theme.dart';
import 'onebox_app.dart';
import 'motion.dart';

/// Root widget: starts the Go core, then shows the shell.
class OneBoxRoot extends StatefulWidget {
  const OneBoxRoot({super.key, this.initialLink});
  final String? initialLink;

  @override
  State<OneBoxRoot> createState() => _OneBoxRootState();
}

class _OneBoxRootState extends State<OneBoxRoot> {
  late final AppState _app = AppState(
    CoreClient(),
    initialLink: widget.initialLink,
  );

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
    final keepCore =
        Platform.isAndroid &&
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
        Motion.enabled = settings.animations;
        final systemDark =
            WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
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
          supportedLocales: const [
            Locale('ru'),
            Locale('en'),
            Locale('fa'),
            Locale('zh'),
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: ThemeData(
            brightness: dark ? Brightness.dark : Brightness.light,
            scaffoldBackgroundColor: resolveColors(
              theme,
              systemDark,
            ).background,
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: !settings.animations),
            child: OneBoxTheme(
              theme: theme,
              language: language,
              fontScale: settings.fontScale,
              systemDark: systemDark,
              child: child ?? const SizedBox.shrink(),
            ),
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
                style: context.suiTheme.textStyles.headline1.copyWith(
                  color: colors.onBackground,
                ),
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
                style: context.suiTheme.textStyles.body2.copyWith(
                  color: colors.onBackgroundVariant,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                SuiButton(
                  onPressed: onAction,
                  child: Text(
                    actionLabel!,
                    style: context.suiTheme.textStyles.button,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
