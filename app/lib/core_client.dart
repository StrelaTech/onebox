import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class CoreRpcError implements Exception {
  CoreRpcError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Launches the Go core daemon and talks JSON-RPC over its loopback WebSocket.
class CoreClient {
  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  Process? _process;
  int _nextId = 1;
  final Map<int, Completer<dynamic>> _pending = {};
  final _events = StreamController<Map<String, dynamic>>.broadcast();

  static const _coreChannel = MethodChannel('onebox/core');
  static const _vpnChannel = MethodChannel('onebox/vpn');

  Stream<Map<String, dynamic>> get events => _events.stream;

  bool get isConnected => _channel != null;

  static Map<String, dynamic> _decodeHandshake(String line) {
    try {
      final obj = jsonDecode(line.trim());
      if (obj is Map) return Map<String, dynamic>.from(obj);
    } catch (_) {}
    throw StateError('Bad core handshake: $line');
  }

  Future<void> start() async {
    if (_channel != null) return;
    if (Platform.isAndroid) {
      await _startAndroid();
    } else {
      await _startDesktop();
    }
  }

  Future<void> _startAndroid() async {
    final support = await getApplicationSupportDirectory();
    final dataDir = _join(support.path, 'data');
    await Directory(dataDir).create(recursive: true);
    final tunSocket = _join(support.path, 'tun.sock');
    final handshake = await _coreChannel.invokeMethod<Map>('startCore', {
      'dataDir': dataDir,
      'tunSocket': tunSocket,
    });
    final map = Map<String, dynamic>.from(handshake ?? {});
    await _connectWs(map);
  }

  Future<void> _startDesktop() async {
    final support = await getApplicationSupportDirectory();
    final dataDir = _join(support.path, 'data');
    await Directory(dataDir).create(recursive: true);
    final exe = _findCoreBinary();
    if (exe == null) {
      throw StateError('onebox-core binary not found next to the app');
    }
    final proc = await Process.start(exe, ['--data-dir=$dataDir']);
    _process = proc;
    proc.stderr.transform(utf8.decoder).listen((_) {});
    final handshakeCompleter = Completer<Map<String, dynamic>>();
    final stdoutSub = proc.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      if (!handshakeCompleter.isCompleted && line.trim().startsWith('{')) {
        try {
          handshakeCompleter.complete(_decodeHandshake(line));
        } catch (e) {
          handshakeCompleter.completeError(e);
        }
      }
    }, onDone: () {
      if (!handshakeCompleter.isCompleted) {
        handshakeCompleter.completeError(StateError('onebox-core exited early'));
      }
    });
    proc.exitCode.then((_) {
      stdoutSub.cancel();
      if (!handshakeCompleter.isCompleted) {
        handshakeCompleter.completeError(StateError('onebox-core exited early'));
      }
    });
    final handshake = await handshakeCompleter.future.timeout(const Duration(seconds: 15));
    await _connectWs(handshake);
  }

  String? _findCoreBinary() {
    final name = Platform.isWindows ? 'onebox-core.exe' : 'onebox-core';
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = <String>[
      if (Platform.environment['ONEBOX_CORE_BINARY'] != null)
        Platform.environment['ONEBOX_CORE_BINARY']!,
      _join(exeDir, name),
      _join(_join(exeDir, 'lib'), name),
      _join(_join(exeDir, 'data'), name),
      _join(Directory.current.path, name),
      _join(_join(Directory.current.path, 'core'), name),
      _join(_join(_join(Directory.current.path, '..'), 'core'), name),
      _join(_join(_join(Directory.current.path, 'core'), 'bin'), name),
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }

  Future<void> _connectWs(Map<String, dynamic> handshake) async {
    final port = handshake['port'];
    final token = handshake['token'];
    final channel = WebSocketChannel.connect(
      Uri.parse('ws://127.0.0.1:$port/ws?token=$token'),
    );
    await channel.ready;
    _channel = channel;
    _sub = channel.stream.listen((raw) {
      try {
        final msg = jsonDecode(raw as String);
        if (msg is! Map) return;
        final map = Map<String, dynamic>.from(msg);
        if (map.containsKey('event')) {
          _events.add({
            'event': map['event'],
            'data': map['data'],
          });
        } else if (map.containsKey('id')) {
          final id = map['id'];
          final key = id is num ? id.toInt() : int.tryParse('$id');
          if (key != null) {
            final c = _pending.remove(key);
            if (c != null) {
              final err = map['error'];
              if (err is Map) {
                c.completeError(CoreRpcError('${err['message'] ?? 'RPC error'}'));
              } else {
                c.complete(map['result']);
              }
            }
          }
        }
      } catch (_) {}
    }, onDone: () {
      for (final c in _pending.values) {
        if (!c.isCompleted) c.completeError(CoreRpcError('core connection closed'));
      }
      _pending.clear();
    });
  }

  Future<dynamic> call(String method, [Map<String, dynamic>? params]) async {
    final channel = _channel;
    if (channel == null) throw CoreRpcError('core is not connected');
    final id = _nextId++;
    final completer = Completer<dynamic>();
    _pending[id] = completer;
    channel.sink.add(jsonEncode({
      'id': id,
      'method': method,
      if (params != null) 'params': params,
    }));
    return completer.future.timeout(const Duration(seconds: 120), onTimeout: () {
      _pending.remove(id);
      throw CoreRpcError('$method timed out');
    });
  }

  Future<T> callAs<T>(String method, [Map<String, dynamic>? params]) async {
    final r = await call(method, params);
    return r as T;
  }

  // ── Platform channel helpers ────────────────────────────────────────────

  Future<bool> requestVpnPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final ok = await _vpnChannel.invokeMethod<bool>('prepareVpn');
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> hasVpnPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final ok = await _vpnChannel.invokeMethod<bool>('hasVpnPermission');
      return ok ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> startAndroidVpn({int? mtu, String? excludedRoutes}) async {
    if (!Platform.isAndroid) return;
    await _vpnChannel.invokeMethod('startVpn', {
      'mtu': mtu ?? 1500,
      'excludedRoutes': excludedRoutes ?? '',
    });
  }

  Future<void> stopAndroidVpn() async {
    if (!Platform.isAndroid) return;
    await _vpnChannel.invokeMethod('stopVpn');
  }

  Future<void> updateAndroidNotification(String title, String text, {bool active = true}) async {
    if (!Platform.isAndroid) return;
    try {
      await _vpnChannel.invokeMethod('updateNotification', {
        'title': title,
        'text': text,
        'active': active,
      });
    } catch (_) {}
  }

  Future<void> shutdown({bool stopAndroidCore = true}) async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    if (Platform.isAndroid) {
      if (stopAndroidCore) {
        try {
          await _coreChannel.invokeMethod('stopCore');
        } catch (_) {}
      }
    } else {
      _process?.kill();
      _process = null;
    }
  }

  static String _join(String a, String b) {
    if (a.endsWith('/') || a.endsWith('\\')) return '$a$b';
    return Platform.isWindows ? '$a\\$b' : '$a/$b';
  }
}
