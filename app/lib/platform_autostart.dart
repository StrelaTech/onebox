import 'dart:io';

/// Serializes autostart changes so fast toggles cannot race each other.
Future<void> _queue = Future.value();

/// Enables or disables launching OneBox at user login on desktop platforms.
///
/// - Linux: ~/.config/autostart/onebox.desktop (XDG Autostart).
/// - Windows: HKCU\Software\Microsoft\Windows\CurrentVersion\Run.
/// - Android uses BootReceiver, so it is a no-op there.
Future<void> syncAutoStart(bool enabled) {
  final next = _queue.then((_) => _syncAutoStart(enabled)).catchError((_) {});
  _queue = next;
  return next;
}

Future<void> _syncAutoStart(bool enabled) async {
  if (Platform.isAndroid || Platform.isIOS) return;
  if (Platform.isLinux) {
    await _syncLinux(enabled);
  } else if (Platform.isWindows) {
    await _syncWindows(enabled);
  }
}

Future<void> _syncLinux(bool enabled) async {
  final home = Platform.environment['HOME'];
  if (home == null || home.isEmpty) return;
  final xdgConfig = Platform.environment['XDG_CONFIG_HOME'];
  final base = (xdgConfig != null && xdgConfig.isNotEmpty)
      ? xdgConfig
      : '$home/.config';
  final dir = Directory('$base/autostart');
  final file = File('${dir.path}/onebox.desktop');
  if (!enabled) {
    if (await file.exists()) await file.delete();
    return;
  }
  await dir.create(recursive: true);
  final exec = _linuxExecutable(home);
  final escaped = exec.replaceAll('\\', '\\\\').replaceAll('"', '\\"');
  final content = '[Desktop Entry]\n'
      'Type=Application\n'
      'Name=OneBox\n'
      'Comment=VPN client OneBox (xray)\n'
      'Exec="$escaped"\n'
      'Terminal=false\n'
      'X-GNOME-Autostart-enabled=true\n'
      'Hidden=false\n';
  await file.writeAsString(content, flush: true);
}

/// Prefers the installed wrapper script because it adds privbin to PATH.
String _linuxExecutable(String home) {
  final appImage = Platform.environment['APPIMAGE'];
  if (appImage != null && appImage.isNotEmpty) return appImage;
  final exe = Platform.resolvedExecutable;
  final candidates = <String>[
    if (exe.startsWith('/opt/onebox/')) '/usr/bin/onebox',
    if (exe.startsWith('$home/.local/opt/onebox/'))
      '$home/.local/bin/onebox',
  ];
  for (final candidate in candidates) {
    if (File(candidate).existsSync()) return candidate;
  }
  return exe;
}

Future<void> _syncWindows(bool enabled) async {
  const key = r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run';
  if (enabled) {
    final exe = Platform.resolvedExecutable;
    await Process.run(
      'reg',
      ['add', key, '/v', 'OneBox', '/t', 'REG_SZ', '/d', '"$exe"', '/f'],
    );
  } else {
    await Process.run('reg', ['delete', key, '/v', 'OneBox', '/f']);
  }
}
