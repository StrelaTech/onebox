import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';
import '../qr_utils.dart';

String importReasonText(String reason, OneBoxStrings s) {
  switch (reason) {
    case 'insecure_url':
    case 'INSECURE_URL':
      return s.errorInsecureConnection;
    case 'invalid_url':
    case 'INVALID_URL':
      return s.errorInvalidUrl;
    case 'network':
    case 'NETWORK':
      return s.errorNetwork;
    case 'empty_content':
    case 'EMPTY_CONTENT':
      return s.errorNoServersInSubscription;
    case 'no_new_servers':
    case 'NO_NEW_SERVERS':
      return s.noNewServers;
    default:
      return s.unrecognizedInput;
  }
}

String importResultMessage(ImportResult result, OneBoxStrings s) {
  if (result.ok) {
    final sub = result.subscription;
    if (sub != null && sub.isServersProfile) {
      return s.addedServers(result.serversAdded);
    }
    final title = sub?.title ?? '';
    if (result.created) return s.subscriptionAdded(title, result.serversCount);
    return s.subscriptionUpdated(title, result.serversCount);
  }
  return importReasonText(result.reason, s);
}

Future<void> showSubscriptionImportDialog(BuildContext context, AppState app) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => SubscriptionImportDialog(app: app),
  );
}

class SubscriptionImportDialog extends StatefulWidget {
  const SubscriptionImportDialog({super.key, required this.app});
  final AppState app;

  @override
  State<SubscriptionImportDialog> createState() => _SubscriptionImportDialogState();
}

class _SubscriptionImportDialogState extends State<SubscriptionImportDialog> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _message;
  bool _messageError = false;

  OneBoxStrings get s => widget.app.s;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit(String raw) async {
    final source = raw.trim();
    if (source.isEmpty) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    ImportResult result;
    try {
      result = await widget.app.addText(source);
    } catch (_) {
      result = ImportResult(ok: false, reason: 'network');
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _message = importResultMessage(result, s);
      _messageError = !result.ok;
      final sub = result.subscription;
      if (result.ok &&
          (result.created || (sub != null && sub.isServersProfile))) {
        _controller.clear();
      }
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = (data?.text ?? '').trim();
    if (text.isEmpty) {
      setState(() {
        _message = s.clipboardNoHttpsUrl;
        _messageError = true;
      });
      return;
    }
    final looksRecognized = text.toLowerCase().startsWith('http') ||
        text.contains('://') ||
        text.trimLeft().startsWith('{') ||
        text.trimLeft().startsWith('[') ||
        text.startsWith('onebox1:');
    if (!looksRecognized) {
      setState(() {
        _message = s.clipboardNoHttpsUrl;
        _messageError = true;
      });
      return;
    }
    _controller.text = text;
    setState(() => _message = null);
  }

  Future<void> _scan() async {
    final contents = await scanQrCode(context, prompt: s.scanQrPrompt);
    if (!mounted) return;
    if (contents == null || contents.isEmpty) return;
    _controller.text = contents;
    setState(() => _message = null);
    await _submit(contents);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return SuiDialog(
      title: s.subscriptionDialogTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SuiTextField(
              controller: _controller,
              placeholder: s.subscriptionUrlLabel,
              maxLines: 5,
              enabled: !_loading,
              leading: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Icon(Icons.link, size: 20, color: colors.onSurfaceContainerVariant),
              ),
              trailing: IconButton(
                onPressed: _loading ? null : _paste,
                tooltip: s.pasteFromClipboard,
                icon: Icon(Icons.content_paste, size: 20, color: colors.onSurfaceContainerVariant),
              ),
              onChanged: (_) {
                if (_message != null) setState(() => _message = null);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DialogAction(
                    icon: Icons.qr_code_scanner,
                    label: s.scanQrAction,
                    enabled: !_loading,
                    onTap: _scan,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DialogAction(
                    icon: Icons.content_paste,
                    label: s.pasteAction,
                    enabled: !_loading,
                    onTap: _paste,
                  ),
                ),
              ],
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(
                _message!,
                style: context.suiTheme.textStyles.footnote2
                    .copyWith(color: _messageError ? colors.error : colors.primary),
              ),
            ],
            if (_loading) ...[
              const SizedBox(height: 14),
              const SuiInfiniteProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                s.importingSubscription,
                style: context.suiTheme.textStyles.footnote2
                    .copyWith(color: colors.onSurfaceContainerVariant),
              ),
            ],
            const SizedBox(height: 18),
            SuiButton(
              onPressed: (_loading || _controller.text.trim().isEmpty) ? null : () => _submit(_controller.text),
              child: Text(s.importAction, style: context.suiTheme.textStyles.button),
            ),
          ],
        ),
      ),
    );
  }
}

class _DialogAction extends StatelessWidget {
  const _DialogAction({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    return Material(
      color: colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: enabled ? colors.primary : colors.onSurfaceContainerVariant),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.suiTheme.textStyles.footnote1.copyWith(
                    color: enabled ? colors.primary : colors.onSurfaceContainerVariant,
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

class SubscriptionShareDialog extends StatefulWidget {
  const SubscriptionShareDialog({super.key, required this.app});
  final AppState app;

  @override
  State<SubscriptionShareDialog> createState() => _SubscriptionShareDialogState();
}

class _SubscriptionShareDialogState extends State<SubscriptionShareDialog> {
  bool _loading = false;
  String? _message;
  bool _messageError = false;
  String? _payload;
  bool _payloadLoaded = false;

  OneBoxStrings get s => widget.app.s;

  @override
  void initState() {
    super.initState();
    _loadPayload();
  }

  Future<void> _loadPayload() async {
    try {
      final payload = await widget.app.sharePayload();
      if (!mounted) return;
      setState(() {
        _payload = payload.trim().isEmpty ? null : payload;
        _payloadLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _payload = null;
        _payloadLoaded = true;
      });
    }
  }

  Future<void> _scan() async {
    final contents = await scanQrCode(context, prompt: s.shareScanPrompt);
    if (!mounted) return;
    if (contents == null || contents.isEmpty) {
      setState(() {
        _message = s.shareImportFailed;
        _messageError = true;
      });
      return;
    }
    setState(() {
      _loading = true;
      _message = null;
    });
    SharedImportResult? res;
    try {
      res = await widget.app.importShared(contents);
    } catch (_) {
      res = null;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (res == null || !res.recognized) {
        _message = s.shareImportFailed;
        _messageError = true;
      } else if (res.subscriptionsAdded == 0 && res.serversAdded == 0 && res.failed == 0) {
        _message = s.shareNothingNew;
        _messageError = false;
      } else if (res.failed > 0) {
        _message = s.shareImportPartial(res.subscriptionsAdded, res.serversAdded, res.failed);
        _messageError = true;
      } else {
        _message = s.shareImported(res.subscriptionsAdded, res.serversAdded);
        _messageError = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.suiColors;
    final payload = _payload;
    return SuiDialog(
      title: s.shareDialogTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_payloadLoaded)
              const Center(child: SuiCircularProgressIndicator(size: 28))
            else if (payload == null)
              Text(
                s.shareEmpty,
                textAlign: TextAlign.center,
                style: context.suiTheme.textStyles.footnote2
                    .copyWith(color: colors.onSurfaceContainerVariant),
              )
            else ...[
              Center(
                child: Container(
                  width: 260,
                  height: 260,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Builder(builder: (context) {
                    try {
                      return _QrImage(payload: payload, onError: () {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            setState(() {
                              _payload = null;
                              _payloadLoaded = false;
                              _message = s.shareQrTooLarge;
                              _messageError = true;
                            });
                          }
                        });
                      });
                    } catch (_) {
                      return const SizedBox.shrink();
                    }
                  }),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                s.shareQrHint,
                textAlign: TextAlign.center,
                style: context.suiTheme.textStyles.footnote2
                    .copyWith(color: colors.onSurfaceContainerVariant),
              ),
            ],
            const SizedBox(height: 12),
            SuiButton(
              onPressed: _loading ? null : _scan,
              leading: const Icon(Icons.qr_code_scanner, size: 18),
              child: Text(s.shareScanAction, style: context.suiTheme.textStyles.button),
            ),
            if (_loading) ...[
              const SizedBox(height: 12),
              const SuiInfiniteProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                s.shareImporting,
                textAlign: TextAlign.center,
                style: context.suiTheme.textStyles.footnote2
                    .copyWith(color: colors.onSurfaceContainerVariant),
              ),
            ],
            if (_message != null) ...[
              const SizedBox(height: 10),
              Text(
                _message!,
                textAlign: TextAlign.center,
                style: context.suiTheme.textStyles.footnote2
                    .copyWith(color: _messageError ? colors.error : colors.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// qr_flutter wrapper kept separate so oversized payloads report an error.
class _QrImage extends StatelessWidget {
  const _QrImage({required this.payload, required this.onError});
  final String payload;
  final VoidCallback onError;

  @override
  Widget build(BuildContext context) {
    return QrImageView(
      data: payload,
      version: QrVersions.auto,
      gapless: true,
      backgroundColor: Colors.white,
      errorStateBuilder: (context, error) {
        onError();
        return const SizedBox.shrink();
      },
    );
  }
}
