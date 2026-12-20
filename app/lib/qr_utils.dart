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

/// Maximum size of a text file (config, subscription, JSON) imported by the UI.
const int maxImportTextBytes = 32 * 1024 * 1024;

/// How long the app waits for a native file dialog before giving up. A stuck
/// desktop portal would otherwise keep the request pending forever and the
/// button would look dead; timing out recovers with a "cancelled" result.
const Duration _pickerTimeout = Duration(minutes: 10);

Future<T?> _withPickerTimeout<T>(Future<T?> future) {
  return future.timeout(_pickerTimeout, onTimeout: () => null);
}

/// Maximum size of a QR image picked from disk.
const int maxQrImageBytes = 64 * 1024 * 1024;

Future<Uint8List?> _readFileBytes(String path, {required int maxBytes}) async {
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    if (await file.length() > maxBytes) return null;
    return await file.readAsBytes();
  } catch (_) {
    return null;
  }
}

/// Asks the user to pick an existing path on Linux when the XDG portal fails.
Future<String?> _pickPathFallbackLinux(String title) async {
  if (!Platform.isLinux) return null;
  final commands = <List<String>>[
    ['zenity', '--file-selection', '--title=$title'],
    ['kdialog', '--getopenfilename', Platform.environment['HOME'] ?? '.', '*'],
  ];
  for (final cmd in commands) {
    try {
      final res = await Process.run(cmd.first, cmd.sublist(1));
      final path = (res.stdout as String?)?.trim() ?? '';
      if (res.exitCode == 0 && path.isNotEmpty) return path;
      return null; // cancelled
    } catch (_) {}
  }
  return null;
}

/// Opens the save dialog on Linux when the XDG portal fails.
Future<String?> _savePathFallbackLinux(String title, String fileName) async {
  if (!Platform.isLinux) return null;
  final commands = <List<String>>[
    ['zenity', '--file-selection', '--save', '--confirm-overwrite', '--title=$title', '--filename=$fileName'],
    ['kdialog', '--getsavefilename', fileName, '*'],
  ];
  for (final cmd in commands) {
    try {
      final res = await Process.run(cmd.first, cmd.sublist(1));
      final path = (res.stdout as String?)?.trim() ?? '';
      if (res.exitCode == 0 && path.isNotEmpty) return path;
      return null; // cancelled
    } catch (_) {}
  }
  return null;
}

/// Lets the user pick an image file and decodes a QR code from it.
Future<String?> pickQrImage() async {
  Uint8List? bytes;
  try {
    final result = await _withPickerTimeout(FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: Platform.isAndroid,
    ));
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    if (file.size > maxQrImageBytes) return null;
    bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await _readFileBytes(file.path!, maxBytes: maxQrImageBytes);
    }
  } catch (_) {
    final path = await _pickPathFallbackLinux('QR');
    if (path != null) {
      bytes = await _readFileBytes(path, maxBytes: maxQrImageBytes);
    }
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
    String? path;
    if (Platform.isAndroid) {
      // On Android the picker returns a content URI and writes the bytes itself.
      final dot = fileName.lastIndexOf('.');
      final ext = dot > 0 && dot < fileName.length - 1
          ? fileName.substring(dot + 1).toLowerCase()
          : 'txt';
      path = await _withPickerTimeout(FilePicker.platform.saveFile(
        dialogTitle: fileName,
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: [ext],
        bytes: Uint8List.fromList(utf8.encode(text)),
      ));
      if (path == null) return false;
      try {
        final f = File(path);
        if (!await f.exists() || await f.length() == 0) {
          await f.writeAsString(text, flush: true);
        }
      } catch (_) {}
      return true;
    }
    // Desktop: pick a destination without bytes, then write it as UTF-8.
    // FileType.any lets the user keep any extension (json, txt, conf, ...).
    try {
      path = await _withPickerTimeout(FilePicker.platform.saveFile(
        dialogTitle: fileName,
        fileName: fileName,
        type: FileType.any,
      ));
    } catch (_) {
      path = await _savePathFallbackLinux(fileName, fileName);
    }
    if (path == null || path.trim().isEmpty) return false;
    final f = File(path);
    await f.writeAsString(text, flush: true);
    return true;
  } catch (_) {
    return false;
  }
}

/// Picks a file and returns its UTF-8 text, or null when cancelled/unreadable.
Future<String?> pickTextFile() async {
  Uint8List? bytes;
  try {
    final result = await _withPickerTimeout(FilePicker.platform.pickFiles(
      type: FileType.any,
      withData: Platform.isAndroid,
    ));
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    if (file.size > maxImportTextBytes) return null;
    bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await _readFileBytes(file.path!, maxBytes: maxImportTextBytes);
    }
  } catch (_) {
    final path = await _pickPathFallbackLinux('OneBox');
    if (path != null) {
      bytes = await _readFileBytes(path, maxBytes: maxImportTextBytes);
    }
  }
  if (bytes == null || bytes.length > maxImportTextBytes) return null;
  final text = utf8.decode(bytes, allowMalformed: true);
  return text.trim().isEmpty ? null : text;
}

/// Copies text to the clipboard.
Future<void> copyToClipboard(String text) async {
  await Clipboard.setData(ClipboardData(text: text));
}
