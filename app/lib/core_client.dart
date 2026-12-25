import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class AndroidAppInfo {
  const AndroidAppInfo({required this.packageName, required this.label});
  final String packageName;
  final String label;

  factory AndroidAppInfo.fromMap(Map<Object?, Object?> m) => AndroidAppInfo(
    packageName: '${m['packageName'] ?? ''}',
    label: '${m['label'] ?? m['packageName'] ?? ''}',
  );
}

class CoreRpcError implements Exception {
  CoreRpcError(this.message);
  final String message;
  @override
  String toString() => message;
}

// ── C ABI bindings ──────────────────────────────────────────────────────────

typedef _StartNative = Int32 Function(
  Pointer<Utf8> dataDir,
  Pointer<Utf8> tunSocket,
  Pointer<Utf8> xrayBin,
);
typedef _StartDart = int Function(
  Pointer<Utf8> dataDir,
  Pointer<Utf8> tunSocket,
  Pointer<Utf8> xrayBin,
);

typedef _CallNative = Pointer<Utf8> Function(
  Pointer<Utf8> method,
  Pointer<Utf8> params,
);
typedef _CallDart = Pointer<Utf8> Function(
  Pointer<Utf8> method,
  Pointer<Utf8> params,
);

typedef _StopNative = Void Function();
typedef _StopDart = void Function();

typedef _SetEventCbNative = Void Function(Uint64 cb);
typedef _SetEventCbDart = void Function(int cb);

typedef _PollEventNative = Pointer<Utf8> Function();
typedef _PollEventDart = Pointer<Utf8> Function();

typedef _LastErrorNative = Pointer<Utf8> Function();
typedef _LastErrorDart = Pointer<Utf8> Function();

typedef _FreeNative = Void Function(Pointer<Void> ptr);
typedef _FreeDart = void Function(Pointer<Void> ptr);

/// Runs one RPC call in a short-lived isolate so the UI isolate never blocks.
String _callNativeInIsolate(String libPath, String method, String? paramsJson) {
  final lib = DynamicLibrary.open(libPath);
  final call = lib.lookupFunction<_CallNative, _CallDart>('onebox_call');
  final free = lib.lookupFunction<_FreeNative, _FreeDart>('onebox_free');
  final methodPtr = method.toNativeUtf8();
  Pointer<Utf8> paramsPtr = nullptr;
  if (paramsJson != null) {
    paramsPtr = paramsJson.toNativeUtf8();
  }
  try {
    final res = call(methodPtr, paramsPtr);
    if (res == nullptr) return '{"error":"empty native response"}';
    try {
      return res.toDartString();
    } finally {
      free(res.cast<Void>());
    }
  } finally {
    malloc.free(methodPtr);
    if (paramsPtr != nullptr) malloc.free(paramsPtr);
  }
}

/// Loads the Go core as a C-shared library and talks to it over FFI.
class CoreClient {
  String? _libPath;
  bool _started = false;

  late _StartDart _start;
  late _StopDart _stop;
  late _SetEventCbDart _setEventCallback;
  late _PollEventDart _pollEvent;
  late _LastErrorDart _lastError;
  late _FreeDart _free;

  NativeCallable<Void Function()>? _eventCallable;
  bool _draining = false;

  final _events = StreamController<Map<String, dynamic>>.broadcast();

  static const _coreChannel = MethodChannel('onebox/core');
  static const _vpnChannel = MethodChannel('onebox/vpn');

  Stream<Map<String, dynamic>> get events => _events.stream;

  bool get isConnected => _started;

  Future<void> start() async {
    if (_started) return;
    final support = await getApplicationSupportDirectory();
    final dataDir = _join(support.path, 'data');
    await Directory(dataDir).create(recursive: true);
    final tunSocket = _join(support.path, 'tun.sock');

    String corePath;
    String xrayPath = '';
    if (Platform.isAndroid) {
      Map? paths;
      try {
        paths = await _coreChannel.invokeMethod<Map>('getCorePaths');
      } catch (_) {}
      corePath = (paths?['coreLibraryPath'] as String?) ?? 'libonebox_core.so';
      xrayPath = (paths?['xrayPath'] as String?) ?? '';
    } else {
      final found = _findCoreLibrary();
      if (found == null) {
        throw StateError('onebox core library not found next to the app');
      }
      corePath = found;
      xrayPath = _findXrayBinary() ?? '';
    }

    final lib = DynamicLibrary.open(corePath);
    _libPath = corePath;
    _start = lib.lookupFunction<_StartNative, _StartDart>('onebox_start');
    _stop = lib.lookupFunction<_StopNative, _StopDart>('onebox_stop');
    _setEventCallback = lib.lookupFunction<_SetEventCbNative, _SetEventCbDart>(
      'onebox_set_event_callback',
    );
    _pollEvent = lib.lookupFunction<_PollEventNative, _PollEventDart>(
      'onebox_poll_event',
    );
    _lastError = lib.lookupFunction<_LastErrorNative, _LastErrorDart>(
      'onebox_last_error',
    );
    _free = lib.lookupFunction<_FreeNative, _FreeDart>('onebox_free');

    _eventCallable = NativeCallable<Void Function()>.listener(_onCoreSignal);
    _setEventCallback(_eventCallable!.nativeFunction.address);

    final dirPtr = dataDir.toNativeUtf8();
    final sockPtr = tunSocket.toNativeUtf8();
    final xrayPtr = xrayPath.toNativeUtf8();
    int rc;
    try {
      rc = _start(dirPtr, sockPtr, xrayPtr);
    } finally {
      malloc.free(dirPtr);
      malloc.free(sockPtr);
      malloc.free(xrayPtr);
    }
    if (rc != 0) {
      final err = _readLastError();
      _setEventCallback(0);
      _eventCallable?.close();
      _eventCallable = null;
      throw CoreRpcError(
        'core start failed: ${err.isEmpty ? 'unknown error' : err}',
      );
    }
    _started = true;
  }

  void _onCoreSignal() {
    if (_draining) return;
    _draining = true;
    try {
      while (true) {
        final ptr = _pollEvent();
        if (ptr == nullptr) break;
        String raw;
        try {
          raw = ptr.toDartString();
        } finally {
          _free(ptr.cast<Void>());
        }
        try {
          final msg = jsonDecode(raw);
          if (msg is Map) {
            final map = Map<String, dynamic>.from(msg);
            if (!_events.isClosed) {
              _events.add({'event': map['event'], 'data': map['data']});
            }
          }
        } catch (_) {}
      }
    } finally {
      _draining = false;
    }
  }

  String _readLastError() {
    final ptr = _lastError();
    if (ptr == nullptr) return '';
    try {
      return ptr.toDartString();
    } finally {
      _free(ptr.cast<Void>());
    }
  }

  String? _findCoreLibrary() {
    final name = Platform.isWindows
        ? 'onebox_core.dll'
        : Platform.isMacOS
        ? 'libonebox_core.dylib'
        : 'libonebox_core.so';
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = <String>[
      if (Platform.environment['ONEBOX_CORE_LIBRARY'] != null)
        Platform.environment['ONEBOX_CORE_LIBRARY']!,
      _join(exeDir, name),
      _join(_join(exeDir, 'lib'), name),
      _join(_join(exeDir, 'data'), name),
      _join(Directory.current.path, name),
      _join(_join(Directory.current.path, 'core'), name),
      _join(_join(_join(Directory.current.path, '..'), 'core'), name),
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }

  String? _findXrayBinary() {
    final name = Platform.isWindows ? 'xray.exe' : 'xray';
    final exeDir = File(Platform.resolvedExecutable).parent.path;
    final candidates = <String>[
      if (Platform.environment['ONEBOX_XRAY_BINARY'] != null)
        Platform.environment['ONEBOX_XRAY_BINARY']!,
      _join(exeDir, name),
      _join(_join(exeDir, 'lib'), name),
      _join(_join(exeDir, 'data'), name),
      _join(Directory.current.path, name),
      _join(_join(Directory.current.path, 'core'), name),
      _join(_join(_join(Directory.current.path, '..'), 'core'), name),
    ];
    for (final c in candidates) {
      if (File(c).existsSync()) return c;
    }
    return null;
  }

  Future<dynamic> call(String method, [Map<String, dynamic>? params]) async {
    if (!_started || _libPath == null) {
      throw CoreRpcError('core is not connected');
    }
    final libPath = _libPath!;
    final paramsJson = params == null ? null : jsonEncode(params);
    final raw =
        await Isolate.run(
          () => _callNativeInIsolate(libPath, method, paramsJson),
        ).timeout(
          const Duration(seconds: 120),
          onTimeout: () {
            throw CoreRpcError('$method timed out');
          },
        );
    Map<String, dynamic> map;
    try {
      final decoded = jsonDecode(raw);
      map = Map<String, dynamic>.from(decoded as Map);
    } catch (_) {
      throw CoreRpcError('bad core response');
    }
    if (map.containsKey('error')) {
      throw CoreRpcError('${map['error'] ?? 'RPC error'}');
    }
    return map['result'];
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

  Future<void> startAndroidVpn({
    int? mtu,
    String? excludedRoutes,
    List<String>? directApps,
    List<String>? proxyApps,
  }) async {
    if (!Platform.isAndroid) return;
    await _vpnChannel.invokeMethod('startVpn', {
      'mtu': mtu ?? 1500,
      'excludedRoutes': excludedRoutes ?? '',
      'directApps': directApps ?? const <String>[],
      'proxyApps': proxyApps ?? const <String>[],
    });
  }

  Future<List<AndroidAppInfo>> listAndroidApps() async {
    if (!Platform.isAndroid) return const [];
    final raw = await _vpnChannel.invokeMethod<List<dynamic>>('listApps');
    if (raw == null) return const [];
    return raw
        .whereType<Map>()
        .map((e) => AndroidAppInfo.fromMap(e))
        .where((e) => e.packageName.isNotEmpty)
        .toList();
  }

  Future<void> stopAndroidVpn() async {
    if (!Platform.isAndroid) return;
    await _vpnChannel.invokeMethod('stopVpn');
  }

  Future<void> updateAndroidNotification(
    String title,
    String text, {
    bool active = true,
  }) async {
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
    if (_started) {
      try {
        _stop();
      } catch (_) {}
      _started = false;
    }
    try {
      _setEventCallback(0);
    } catch (_) {}
    _eventCallable?.close();
    _eventCallable = null;
  }

  static String _join(String a, String b) {
    if (a.endsWith('/') || a.endsWith('\\')) return '$a$b';
    return Platform.isWindows ? '$a\\$b' : '$a/$b';
  }
}
