import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:zxing2/qrcode.dart';

/// Decodes a QR code from encoded image bytes (PNG/JPEG/...).
Future<String?> decodeQrFromImageBytes(Uint8List bytes) async {
  try {
    final image = img.decodeImage(bytes);
    if (image == null) return null;
    final rgba = image.convert(numChannels: 4).getBytes(order: img.ChannelOrder.rgba);
    final source = RGBLuminanceSource(
      image.width,
      image.height,
      rgba.buffer.asInt32List(),
    );
    final bitmap = BinaryBitmap(HybridBinarizer(source));
    final result = QRCodeReader().decode(bitmap);
    final text = result.text.trim();
    return text.isEmpty ? null : text;
  } catch (_) {
    return null;
  }
}

/// Lets the user pick an image file and decodes a QR code from it.
Future<String?> pickQrImage() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.image,
    withData: true,
  );
  if (result == null || result.files.isEmpty) return null;
  final file = result.files.first;
  var bytes = file.bytes;
  if (bytes == null && file.path != null) {
    bytes = await File(file.path!).readAsBytes();
  }
  if (bytes == null) return null;
  return decodeQrFromImageBytes(bytes);
}

/// Scans a QR code with the camera on Android, or picks an image elsewhere.
Future<String?> scanQrCode(BuildContext context, {String? prompt}) async {
  if (Platform.isAndroid) {
    final text = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => QrScannerPage(prompt: prompt)),
    );
    return (text == null || text.trim().isEmpty) ? null : text.trim();
  }
  return pickQrImage();
}

class QrScannerPage extends StatefulWidget {
  const QrScannerPage({super.key, this.prompt});
  final String? prompt;

  @override
  State<QrScannerPage> createState() => _QrScannerPageState();
}

class _QrScannerPageState extends State<QrScannerPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.prompt ?? 'QR'),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_done) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw != null && raw.trim().isNotEmpty) {
                  _done = true;
                  Navigator.of(context).pop(raw);
                  return;
                }
              }
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          if (widget.prompt != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: 48,
              child: Text(
                widget.prompt!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 15),
              ),
            ),
        ],
      ),
    );
  }
}

/// Saves text to a user-chosen file. Returns true when saved.
Future<bool> saveTextFile(String fileName, String text) async {
  try {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: fileName,
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: const ['json'],
      bytes: Uint8List.fromList(utf8.encode(text)),
    );
    if (path == null) return false;
    // Some platforms return a path without writing bytes.
    final f = File(path);
    if (!await f.exists() || await f.length() == 0) {
      await f.writeAsString(text);
    }
    return true;
  } catch (_) {
    return false;
  }
}

/// Picks a file and returns its UTF-8 text, or null when cancelled/unreadable.
Future<String?> pickTextFile() async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json', 'txt', 'conf'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    var bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await File(file.path!).readAsBytes();
    }
    if (bytes == null) return null;
    final text = utf8.decode(bytes, allowMalformed: true);
    return text.trim().isEmpty ? null : text;
  } catch (_) {
    return null;
  }
}

/// Copies text to the clipboard.
Future<void> copyToClipboard(String text) async {
  await Clipboard.setData(ClipboardData(text: text));
}
