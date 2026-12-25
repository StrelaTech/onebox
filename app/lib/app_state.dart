import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'core_client.dart';
import 'l10n/strings.dart';
import 'models.dart';
import 'platform_autostart.dart';

class AppState extends ChangeNotifier {
  AppState(this.client, {String? initialLink}) : _deferredLink = initialLink;

  final CoreClient client;

  AppInfo appInfo = AppInfo();
  Settings settings = Settings();
  List<Subscription> subscriptions = [];
  String? selectedSubscriptionId;
  String userConfig = '';
  VpnStatus status = VpnStatus();
  Map<String, PingState> pings = {};
  Map<String, PingState> providerPings = {};
  Traffic traffic = Traffic();
  bool killSwitchActive = false;
  DateTime? connectedSince;
  bool ready = false;
  String? fatalError;
  Future<void> _settingsQueue = Future.value();

  StreamSubscription? _eventSub;
  Timer? _updateTimer;
  final Set<String> _autoRefreshing = {};
  bool _autoUpdateBusy = false;
  static const MethodChannel _linksChannel = MethodChannel('onebox/links');
  String? _deferredLink;

  OneBoxStrings get s => OneBoxStrings.forLanguage(
    AppLanguage.fromCode(settings.language),
    systemLang: PlatformDispatcher.instance.locale.languageCode,
  );

  Subscription? get selectedSubscription {
    for (final sub in subscriptions) {
      if (sub.id == selectedSubscriptionId) return sub;
    }
    return null;
  }

  Server? get selectedServer => selectedSubscription?.selectedServer;

  Future<void> init() async {
    _setupDeepLinks();
    await client.start();
    _eventSub = client.events.listen(_onEvent);
    await reload();
    ready = true;
    notifyListeners();
    unawaited(_startupRefresh());
    unawaited(_startupConnect());
    _startAutoUpdate();
    final deferred = _deferredLink;
    _deferredLink = null;
    if (deferred != null) unawaited(_executeDeepLink(deferred));
  }

  // ── Deep links (onebox://) ───────────────────────────────────────────────

  void _setupDeepLinks() {
    _linksChannel.setMethodCallHandler((call) async {
      if (call.method == 'link' && call.arguments is String) {
        _handleIncomingLink(call.arguments as String);
      }
      return null;
    });
    unawaited(() async {
      try {
        final initial = await _linksChannel.invokeMethod<String>(
          'getInitialLink',
        );
        if (initial != null && initial.trim().isNotEmpty) {
          _handleIncomingLink(initial);
        }
      } catch (_) {}
    }());
  }

  void _handleIncomingLink(String link) {
    if (!ready) {
      _deferredLink = link;
      return;
    }
    unawaited(_executeDeepLink(link));
  }

  Future<void> _executeDeepLink(String raw) async {
    final text = raw.trim();
    final match = RegExp(r'^onebox://', caseSensitive: false).firstMatch(text);
    if (match == null) return;
    final rest = text.substring(match.end);
    final slash = rest.indexOf('/');
    final action = (slash < 0 ? rest : rest.substring(0, slash)).toLowerCase();
    final arg = slash < 0 ? '' : rest.substring(slash + 1);
    try {
      switch (action) {
        case 'connect':
          await connect();
          break;
        case 'disconnect':
          await disconnect();
          break;
        case 'import':
          if (arg.isEmpty) return;
          final decoded = _decodeDeepLinkBase64(arg);
          if (decoded != null) await addText(decoded);
          break;
        case 'add':
          if (arg.isEmpty) return;
          var target = arg;
          try {
            target = Uri.decodeComponent(target);
          } catch (_) {}
          await addText(target);
          break;
        case 'routing':
          if (arg.isEmpty) return;
          final subSlash = arg.indexOf('/');
          final subAction = (subSlash < 0 ? arg : arg.substring(0, subSlash))
              .toLowerCase();
          final payloadArg = subSlash < 0 ? '' : arg.substring(subSlash + 1);
          if (subAction == 'add' || subAction == 'onadd') {
            _addGeoIPFromDeepLink(payloadArg, select: subAction == 'onadd');
          }
          break;
      }
    } catch (_) {}
  }

  String? _decodeDeepLinkBase64(String arg) {
    var payload = arg.trim();
    if (payload.isEmpty) return null;
    try {
      payload = Uri.decodeComponent(payload);
    } catch (_) {}
    payload = payload.replaceAll(RegExp(r'\s+'), '');
    final normalized = payload.replaceAll('-', '+').replaceAll('_', '/');
    final padded = normalized.padRight((normalized.length + 3) ~/ 4 * 4, '=');
    try {
      final decoded = utf8
          .decode(base64.decode(padded), allowMalformed: true)
          .trim();
      return decoded.isEmpty ? null : decoded;
    } catch (_) {
      // Also accept a plain URL not wrapped in base64.
      if (payload.toLowerCase().startsWith('http://') ||
          payload.toLowerCase().startsWith('https://')) {
        return payload;
      }
      return null;
    }
  }

  void _addGeoIPFromDeepLink(String arg, {required bool select}) {
    final decoded = _decodeDeepLinkBase64(arg);
    if (decoded == null) return;
    final entries = _parseGeoPayloads(decoded);
    if (entries.isEmpty) return;
    updateSettings((st) {
      var geoipList = List<GeoIPSource>.from(st.geoipCustom);
      var geositeList = List<GeoIPSource>.from(st.geositeCustom);
      var geoipProvider = st.geoipProvider;
      var geositeProvider = st.geositeProvider;
      for (final entry in entries) {
        final isGeoSite = entry.$1 == 'geosite';
        final list = isGeoSite ? geositeList : geoipList;
        final url = entry.$3;
        final providedName = entry.$2.trim();
        final existingIndex = list.indexWhere((e) => e.url == url);
        GeoIPSource source;
        if (existingIndex >= 0) {
          source = list[existingIndex];
        } else {
          var id =
              'custom-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
          var suffix = 2;
          while (list.any((e) => e.id == id)) {
            id = '$id-$suffix';
            suffix++;
          }
          final name = providedName.isNotEmpty
              ? providedName
              : _geoSourceNameFromUrl(url);
          source = GeoIPSource(id: id, name: name, url: url);
          list.add(source);
        }
        if (isGeoSite) {
          geositeList = list;
          if (select) geositeProvider = source.id;
        } else {
          geoipList = list;
          if (select) geoipProvider = source.id;
        }
      }
      return st.copyWith(
        geoipCustom: geoipList,
        geositeCustom: geositeList,
        geoipProvider: geoipProvider,
        geositeProvider: geositeProvider,
      );
    });
  }

  List<(String kind, String name, String url)> _parseGeoPayloads(
    String payload,
  ) {
    final results = <(String kind, String name, String url)>[];
    final seen = <String>{};

    String? pickString(Map<String, dynamic> map, List<String> keys) {
      for (final key in keys) {
        final value = map[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
      return null;
    }

    String? normalizeUrl(String raw) {
      final normalized = raw.trim().replaceAll(RegExp(r'[),.;]+$'), '');
      final uri = Uri.tryParse(normalized);
      if (uri == null ||
          uri.host.isEmpty ||
          (uri.scheme != 'http' && uri.scheme != 'https')) {
        return null;
      }
      return normalized;
    }

    String inferKind(String? value) {
      final lower = (value ?? '').toLowerCase();
      if (lower.contains('geosite') ||
          lower.contains('domain-list') ||
          lower.contains('dlc.dat')) {
        return 'geosite';
      }
      return 'geoip';
    }

    void addEntry(String kind, String? name, String? rawUrl) {
      if (rawUrl == null || rawUrl.trim().isEmpty) return;
      final url = normalizeUrl(rawUrl);
      if (url == null) return;
      final resolvedKind = kind == 'geosite' ? 'geosite' : 'geoip';
      if (!seen.add('$resolvedKind|$url')) return;
      results.add((resolvedKind, name?.trim() ?? '', url));
    }

    late void Function(
      dynamic node,
      String? inheritedKind,
      String? inheritedName,
      int depth,
    )
    parseNode;

    void parsePlain(String text, String? inheritedKind, String? inheritedName) {
      var raw = text.trim();
      if (raw.isEmpty) return;
      final match = RegExp(r'''https?://[^\s|,;<>"']+''').firstMatch(raw);
      if (match == null) return;
      final url = match.group(0)!;
      var rest =
          (raw.substring(0, match.start) + ' ' + raw.substring(match.end))
              .replaceAll(RegExp(r'[|,;]+'), ' ')
              .trim();
      var kind = inheritedKind;
      if (kind == null) {
        final lowerRest = rest.toLowerCase();
        if (lowerRest.startsWith('geosite')) {
          kind = 'geosite';
          rest = rest.substring(7).replaceAll(RegExp(r'^[:\s-]+'), '').trim();
        } else if (lowerRest.startsWith('geoip')) {
          kind = 'geoip';
          rest = rest.substring(5).replaceAll(RegExp(r'^[:\s-]+'), '').trim();
        } else {
          kind = inferKind('$rest $url');
        }
      }
      var name = rest.isNotEmpty && rest.length <= 80 ? rest : inheritedName;
      if (name == null || name.trim().isEmpty) {
        final uri = Uri.tryParse(url);
        name = uri?.host ?? url;
      }
      addEntry(kind, name, url);
    }

    parseNode =
        (
          dynamic node,
          String? inheritedKind,
          String? inheritedName,
          int depth,
        ) {
          if (node == null || depth > 5) return;
          if (node is List) {
            for (final item in node) {
              parseNode(item, inheritedKind, inheritedName, depth + 1);
            }
            return;
          }
          if (node is String) {
            final s = node.trim();
            if ((s.startsWith('{') && s.endsWith('}')) ||
                (s.startsWith('[') && s.endsWith(']'))) {
              try {
                parseNode(
                  jsonDecode(s),
                  inheritedKind,
                  inheritedName,
                  depth + 1,
                );
                return;
              } catch (_) {}
            }
            parsePlain(s, inheritedKind, inheritedName);
            return;
          }
          if (node is! Map) return;
          final map = Map<String, dynamic>.from(node);
          final typeText = pickString(map, const [
            'type',
            'kind',
            'target',
            'category',
            'sourceType',
            'source_type',
          ]);
          String? kind = inheritedKind;
          if (typeText != null) {
            final lower = typeText.toLowerCase();
            if (lower.contains('site')) {
              kind = 'geosite';
            } else if (lower.contains('ip')) {
              kind = 'geoip';
            }
          }
          final name =
              pickString(map, const ['name', 'title', 'label']) ??
              inheritedName;

          var foundExplicit = false;
          for (final spec in const [
            ('geoip', ['geoipUrl', 'geoip_url']),
            ('geosite', ['geositeUrl', 'geosite_url']),
          ]) {
            for (final key in [spec.$1, ...spec.$2]) {
              if (!map.containsKey(key)) continue;
              final value = map[key];
              if (value is String && value.trim().isNotEmpty) {
                foundExplicit = true;
                addEntry(spec.$1, name, value);
              } else if (value is Map || value is List) {
                foundExplicit = true;
                parseNode(value, spec.$1, name, depth + 1);
              }
            }
          }

          final directUrl = pickString(map, const [
            'url',
            'link',
            'uri',
            'href',
            'source',
            'src',
            'geoUrl',
            'geo_url',
          ]);
          if (directUrl != null) {
            addEntry(
              kind ??
                  inferKind('${name ?? ''} ${map['type'] ?? ''} $directUrl'),
              name,
              directUrl,
            );
            return;
          }
          if (foundExplicit) return;

          for (final key in const [
            'data',
            'item',
            'items',
            'value',
            'source',
          ]) {
            if (map[key] != null) {
              parseNode(map[key], kind, name, depth + 1);
            }
          }
        };

    final trimmed = payload.trim();
    try {
      parseNode(jsonDecode(trimmed), null, null, 0);
    } catch (_) {
      parsePlain(trimmed, null, null);
    }
    return results;
  }

  String _geoSourceNameFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    final host = uri.host.trim();
    if (host.isNotEmpty) return host;
    return url;
  }

  Future<void> refreshGeoIP() async {
    await client.call('geoip.refresh');
  }

  Future<void> refreshGeoSite() async {
    await client.call('geosite.refresh');
  }

  // ── Scheduled subscription updates ───────────────────────────────────────

  void _startAutoUpdate() {
    _updateTimer?.cancel();
    _updateTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(_autoUpdateTick());
    });
  }

  int _defaultUpdateMinutes() {
    switch (settings.updateInterval) {
      case '30m':
        return 30;
      case '60m':
        return 60;
      case '2h':
        return 120;
      case '6h':
        return 360;
      case '12h':
        return 720;
      case '24h':
        return 1440;
      case 'never':
        return 0;
      default:
        return 360;
    }
  }

  Future<void> _autoUpdateTick() async {
    if (_autoUpdateBusy || !ready) return;
    _autoUpdateBusy = true;
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final fallback = _defaultUpdateMinutes();
      for (final sub in List<Subscription>.from(subscriptions)) {
        if (sub.url.trim().isEmpty) continue;
        if (_autoRefreshing.contains(sub.id)) continue;
        final providerMinutes =
            (sub.updateIntervalHrs != null && sub.updateIntervalHrs! > 0)
            ? sub.updateIntervalHrs! * 60
            : 0;
        final interval = providerMinutes > 0 ? providerMinutes : fallback;
        if (interval <= 0) continue;
        final last = sub.lastUpdateMillis;
        if (last > 0 && now - last < interval * 60000) continue;
        _autoRefreshing.add(sub.id);
        try {
          await refreshSubscription(sub.id);
        } catch (_) {
        } finally {
          _autoRefreshing.remove(sub.id);
        }
      }
    } finally {
      _autoUpdateBusy = false;
    }
  }

  bool get _hasProfile {
    final sub = selectedSubscription;
    final hasSubscriptionProfile =
        sub != null && (sub.isJson || sub.selectedServer != null);
    return hasSubscriptionProfile || userConfig.trim().isNotEmpty;
  }

  Future<void> _startupRefresh() async {
    for (final sub in List<Subscription>.from(subscriptions)) {
      if (sub.url.trim().isEmpty) continue;
      try {
        await client.call('subscriptions.refresh', {'id': sub.id});
      } catch (_) {}
    }
    if (subscriptions.any((s) => s.servers.isNotEmpty)) {
      try {
        await client.call('ping.all', {'subscriptionId': ''});
      } catch (_) {}
    }
  }

  Future<void> _startupConnect() async {
    if (status.running || status.starting) return;
    final autoConnect =
        (settings.autoConnect || settings.autoConnectOnBoot) && _hasProfile;
    final killSwitch = settings.killSwitch;
    if (!autoConnect && !killSwitch) return;
    if (Platform.isAndroid && !await client.hasVpnPermission()) return;
    if (autoConnect) {
      await connect();
    } else if (killSwitch) {
      await setKillSwitch(true);
    }
  }

  Future<void> reload() async {
    final info = await client.call('app.info') as Map;
    appInfo = AppInfo.fromJson(Map<String, dynamic>.from(info));
    await _loadState();
  }

  Future<void> _loadState() async {
    final raw = await client.call('state.get') as Map;
    final j = Map<String, dynamic>.from(raw);
    settings = Settings.fromJson(
      j['settings'] is Map
          ? Map<String, dynamic>.from(j['settings'] as Map)
          : {},
    );
    subscriptions = (j['subscriptions'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Subscription.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    selectedSubscriptionId = j['selectedSubscriptionId'] as String?;
    userConfig = (j['userConfig'] as String?) ?? '';
    status = VpnStatus.fromJson(
      j['status'] is Map ? Map<String, dynamic>.from(j['status'] as Map) : null,
    );
    pings = {};
    if (j['pings'] is Map) {
      for (final e in (j['pings'] as Map).entries) {
        if (e.value is Map) {
          pings['${e.key}'] = PingState.fromJson(
            Map<String, dynamic>.from(e.value as Map),
          );
        }
      }
    }
    providerPings = {};
    if (j['providerPings'] is Map) {
      for (final e in (j['providerPings'] as Map).entries) {
        if (e.value is Map) {
          providerPings['${e.key}'] = PingState.fromJson(
            Map<String, dynamic>.from(e.value as Map),
          );
        }
      }
    }
    traffic = Traffic.fromJson(
      j['traffic'] is Map
          ? Map<String, dynamic>.from(j['traffic'] as Map)
          : null,
    );
    killSwitchActive = j['killSwitchActive'] == true;
    if (status.running && connectedSince == null)
      connectedSince = DateTime.now();
    if (status.stopped) connectedSince = null;
    _syncAutoStart();
    notifyListeners();
    _pushNotification();
  }

  void _syncAutoStart() {
    // Android's BootReceiver handles boot start; desktop needs an OS entry.
    unawaited(syncAutoStart(settings.autoConnectOnBoot || settings.killSwitch));
  }

  void _onEvent(Map<String, dynamic> msg) {
    final event = msg['event'] as String?;
    final data = msg['data'];
    switch (event) {
      case 'status':
        if (data is Map) {
          final next = VpnStatus.fromJson(Map<String, dynamic>.from(data));
          final wasRunning = status.running;
          status = next;
          if (next.running) {
            connectedSince ??= DateTime.now();
          } else if (!wasRunning || next.stopped || next.error) {
            connectedSince = null;
          }
          notifyListeners();
          _pushNotification();
        }
        break;
      case 'ping':
        if (data is Map) {
          final id = data['serverId'] as String?;
          if (id != null && data['state'] is Map) {
            pings = {
              ...pings,
              id: PingState.fromJson(
                Map<String, dynamic>.from(data['state'] as Map),
              ),
            };
            notifyListeners();
            _pushNotification();
          }
        }
        break;
      case 'providerPing':
        if (data is Map) {
          final id = data['subscriptionId'] as String?;
          if (id != null && data['state'] is Map) {
            providerPings = {
              ...providerPings,
              id: PingState.fromJson(
                Map<String, dynamic>.from(data['state'] as Map),
              ),
            };
            notifyListeners();
          }
        }
        break;
      case 'settings':
        if (data is Map) {
          settings = Settings.fromJson(Map<String, dynamic>.from(data));
          notifyListeners();
          _pushNotification();
        }
        break;
      case 'subscriptions':
        if (data is Map) {
          final m = Map<String, dynamic>.from(data);
          subscriptions = (m['subscriptions'] as List? ?? const [])
              .whereType<Map>()
              .map((e) => Subscription.fromJson(Map<String, dynamic>.from(e)))
              .toList();
          selectedSubscriptionId = m['selectedSubscriptionId'] as String?;
          notifyListeners();
          _pushNotification();
        }
        break;
      case 'userConfig':
        if (data is String) {
          userConfig = data;
          notifyListeners();
        }
        break;
      case 'traffic':
        if (data is Map) {
          traffic = Traffic.fromJson(Map<String, dynamic>.from(data));
          notifyListeners();
        }
        break;
    }
  }

  // ── Settings ────────────────────────────────────────────────────────────

  void updateSettings(Settings Function(Settings) transform) {
    final previous = settings;
    final next = transform(settings);
    settings = next;
    if (previous.autoConnectOnBoot != next.autoConnectOnBoot ||
        previous.killSwitch != next.killSwitch) {
      _syncAutoStart();
    }
    notifyListeners();
    _pushNotification();
    _settingsQueue = _settingsQueue.then((_) async {
      try {
        final saved = await client.call('settings.update', {
          'settings': next.toJson()..remove('userConfig'),
        });
        if (saved is Map) {
          settings = Settings.fromJson(Map<String, dynamic>.from(saved));
          notifyListeners();
          _pushNotification();
        }
      } catch (_) {}
    });
  }

  Future<void> resetSettings() async {
    final saved = await client.call('settings.reset');
    if (saved is Map) {
      settings = Settings.fromJson(Map<String, dynamic>.from(saved));
      _syncAutoStart();
      notifyListeners();
    }
  }

  Future<void> resetAll() async {
    await client.call('app.reset');
    await _loadState();
  }

  // ── Subscriptions / servers ──────────────────────────────────────────────

  Future<ImportResult> addText(String text) async {
    final raw = await client.call('subscriptions.add', {'text': text});
    if (raw is Map) {
      final res = ImportResult.fromJson(Map<String, dynamic>.from(raw));
      if (res.ok && (res.subscription?.servers.isNotEmpty ?? false)) {
        for (final srv in res.subscription!.servers) {
          pingServer(srv.id);
        }
      }
      return res;
    }
    return ImportResult(reason: 'unrecognized');
  }

  Future<SharedImportResult> importShared(String payload) async {
    final raw = await client.call('subscriptions.importShared', {
      'payload': payload,
    });
    if (raw is Map) {
      return SharedImportResult.fromJson(Map<String, dynamic>.from(raw));
    }
    return SharedImportResult();
  }

  Future<ImportResult> refreshSubscription(String id) async {
    final raw = await client.call('subscriptions.refresh', {'id': id});
    if (raw is Map) {
      final res = ImportResult.fromJson(Map<String, dynamic>.from(raw));
      if (res.ok && res.subscription != null) {
        for (final srv in res.subscription!.servers) {
          pingServer(srv.id);
        }
      }
      return res;
    }
    return ImportResult(reason: 'network');
  }

  Future<void> removeSubscription(String id) async {
    await client.call('subscriptions.remove', {'id': id});
  }

  Future<void> reorderSubscriptions(List<String> ids) async {
    final byId = {for (final sub in subscriptions) sub.id: sub};
    final reordered = <Subscription>[];
    for (final id in ids) {
      final sub = byId.remove(id);
      if (sub != null) reordered.add(sub);
    }
    reordered.addAll(byId.values);
    subscriptions = reordered;
    notifyListeners();
    try {
      await client.call('subscriptions.reorder', {'ids': ids});
    } catch (_) {}
  }

  Future<void> selectSubscription(String? id) async {
    await client.call('subscriptions.select', {'id': id ?? ''});
  }

  Future<void> selectServer(String subscriptionId, String serverId) async {
    await client.call('servers.select', {
      'subscriptionId': subscriptionId,
      'serverId': serverId,
    });
  }

  Future<void> removeServer(String subscriptionId, String serverId) async {
    await client.call('servers.remove', {
      'subscriptionId': subscriptionId,
      'serverId': serverId,
    });
  }

  Future<void> pingServer(String serverId) async {
    pings = {...pings, serverId: PingState(state: 'in_progress')};
    notifyListeners();
    try {
      await client.call('ping.start', {'serverId': serverId});
    } catch (_) {
      pings = {...pings, serverId: PingState(state: 'failed')};
      notifyListeners();
    }
  }

  Future<void> pingAll(String? subscriptionId) async {
    try {
      await client.call('ping.all', {'subscriptionId': subscriptionId ?? ''});
    } catch (_) {}
  }

  Future<void> pingProviders([String? subscriptionId]) async {
    try {
      await client.call('ping.providers', {
        'subscriptionId': subscriptionId ?? '',
      });
    } catch (_) {}
  }

  Future<void> autoSelectServer() async {
    try {
      await client.call('servers.autoSelect');
    } catch (_) {}
  }

  Future<String> serverEditableJson(
    String subscriptionId,
    String serverId,
  ) async {
    final raw = await client.call('servers.editableJson', {
      'subscriptionId': subscriptionId,
      'serverId': serverId,
    });
    if (raw is Map) return '${raw['json'] ?? ''}';
    return '';
  }

  Future<Server?> updateServerJson(
    String subscriptionId,
    String serverId,
    String text,
  ) async {
    try {
      final raw = await client.call('servers.updateJson', {
        'subscriptionId': subscriptionId,
        'serverId': serverId,
        'json': text,
      });
      if (raw is Map && raw['server'] is Map) {
        return Server.fromJson(Map<String, dynamic>.from(raw['server'] as Map));
      }
    } catch (_) {}
    return null;
  }

  Future<String> sharePayload() async {
    final raw = await client.call('servers.share');
    if (raw is Map) return '${raw['payload'] ?? ''}';
    return '';
  }

  Future<String> exportJson() async {
    final raw = await client.call('servers.export');
    if (raw is Map) return '${raw['json'] ?? ''}';
    return '';
  }

  // ── VPN ─────────────────────────────────────────────────────────────────

  Future<void> connect() async {
    if (status.starting || status.running) return;
    final mode = settings.connectionMode;
    try {
      if (Platform.isAndroid) {
        final ok = await client.requestVpnPermission();
        if (!ok) return;
        if (mode != 'proxy') {
          await client.startAndroidVpn(
            mtu: settings.network.mtu,
            excludedRoutes: settings.network.excludedRoutes,
            directApps: settings.network.directApps,
            proxyApps: settings.network.proxyApps,
          );
        }
      }
      status = VpnStatus(state: 'starting');
      notifyListeners();
      _pushNotification();
      await client.call('vpn.connect');
    } catch (e) {
      status = VpnStatus(state: 'error', message: '$e');
      connectedSince = null;
      notifyListeners();
      _pushNotification();
      if (Platform.isAndroid && mode != 'proxy') {
        await client.stopAndroidVpn();
      }
    }
  }

  Future<void> disconnect() async {
    try {
      await client.call('vpn.disconnect');
      if (Platform.isAndroid && !settings.killSwitch) {
        await client.stopAndroidVpn();
      }
      connectedSince = null;
      notifyListeners();
      _pushNotification();
    } catch (e) {
      status = VpnStatus(state: 'error', message: '$e');
      notifyListeners();
    }
  }

  Future<void> setKillSwitch(bool enabled) async {
    if (enabled) {
      if (Platform.isAndroid &&
          !status.running &&
          !status.starting &&
          !killSwitchActive) {
        final ok = await client.requestVpnPermission();
        if (!ok) return;
        await client.startAndroidVpn(
          mtu: settings.network.mtu,
          excludedRoutes: settings.network.excludedRoutes,
          directApps: settings.network.directApps,
          proxyApps: settings.network.proxyApps,
        );
      }
      updateSettings((s) => s.copyWith(killSwitch: true));
      try {
        await client.call('vpn.killSwitch', {'enabled': true});
        killSwitchActive = true;
        notifyListeners();
        _pushNotification();
      } catch (_) {
        updateSettings((s) => s.copyWith(killSwitch: false));
        if (Platform.isAndroid && !status.running) {
          killSwitchActive = false;
          await client.stopAndroidVpn();
        }
      }
    } else {
      updateSettings((s) => s.copyWith(killSwitch: false));
      try {
        await client.call('vpn.killSwitch', {'enabled': false});
      } catch (_) {}
      killSwitchActive = false;
      notifyListeners();
      if (Platform.isAndroid && !status.running) {
        await client.stopAndroidVpn();
      }
      _pushNotification();
    }
  }

  // ── Logs ────────────────────────────────────────────────────────────────

  Future<(String, List<LogEntry>)> logsTail([int limitBytes = 262144]) async {
    final raw = await client.call('logs.tail', {'limitBytes': limitBytes});
    if (raw is Map) {
      final text = '${raw['text'] ?? ''}';
      final entries = (raw['entries'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => LogEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      return (text, entries);
    }
    return ('', <LogEntry>[]);
  }

  Future<void> clearLogs() async {
    await client.call('logs.clear');
  }

  // ── Notification ────────────────────────────────────────────────────────

  void _pushNotification() {
    if (!Platform.isAndroid) return;
    final st = s;
    String title;
    String text;
    if (killSwitchActive) {
      title = 'OneBox · ${st.killSwitch}';
      text = st.notificationKillSwitch;
    } else if (status.stopped) {
      client.updateAndroidNotification(
        'OneBox',
        st.vpnActiveNotification,
        active: false,
      );
      return;
    } else if (status.starting) {
      title = st.notificationConnectingTitle;
      text = st.vpnActiveNotification;
    } else if (status.running) {
      title = st.notificationRunning;
      final sub = selectedSubscription;
      final server = sub?.selectedServer;
      final serverName =
          server?.name ?? (sub == null ? st.configMode : sub.title);
      final ping = server == null ? null : pings[server.id];
      final pingText = (ping != null && ping.ok)
          ? st.notificationPing(st.pingMs(ping.millis))
          : st.notificationPingNa;
      final mode = switch (settings.connectionMode) {
        'proxy' => st.notificationModeProxy,
        'tun+proxy' => st.notificationModeTunProxy,
        _ => st.notificationModeTun,
      };
      text = '${st.notificationServer(serverName)} · $pingText · $mode';
    } else if (status.error) {
      title = 'OneBox · ${st.statusErrorShort}';
      text = status.message;
    } else {
      title = 'OneBox';
      text = st.vpnActiveNotification;
    }
    client.updateAndroidNotification(title, text, active: true);
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _eventSub?.cancel();
    try {
      _linksChannel.setMethodCallHandler(null);
    } catch (_) {}
    super.dispose();
  }
}
