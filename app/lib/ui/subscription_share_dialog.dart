import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:sui/sui.dart';

import '../app_state.dart';
import '../l10n/strings.dart';
import '../models.dart';
import '../qr_utils.dart';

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
              leading: const SuiIcon(SuiIcons.camera, size: 18),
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
