// Data models mirroring core/internal/model JSON shapes.

int _asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

int? _asIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

double _asDouble(dynamic v, [double fallback = 1]) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? fallback;
  return fallback;
}

bool _asBool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  return fallback;
}

String _asString(dynamic v, [String fallback = '']) {
  if (v is String) return v;
  if (v == null) return fallback;
  return '$v';
}

class Server {
  Server({
    this.id = '',
    this.name = '',
    this.protocol = 'UNKNOWN',
    this.address = '',
    this.port = 0,
    this.credential = '',
    this.extra = '',
    this.network = '',
    this.security = '',
    this.sni = '',
    this.alpn = '',
    this.fingerprint = '',
    this.publicKey = '',
    this.shortId = '',
    this.spiderX = '',
    this.path = '',
    this.host = '',
    this.serviceName = '',
    this.obfsPassword = '',
    this.allowInsecure = false,
    this.rawUrl = '',
    this.json = '',
    this.flag = '',
  });

  final String id;
  final String name;
  final String protocol;
  final String address;
  final int port;
  final String credential;
  final String extra;
  final String network;
  final String security;
  final String sni;
  final String alpn;
  final String fingerprint;
  final String publicKey;
  final String shortId;
  final String spiderX;
  final String path;
  final String host;
  final String serviceName;
  final String obfsPassword;
  final bool allowInsecure;
  final String rawUrl;
  final String json;
  final String flag;

  factory Server.fromJson(Map<String, dynamic> j) => Server(
        id: _asString(j['id']),
        name: _asString(j['name']),
        protocol: _asString(j['protocol'], 'UNKNOWN'),
        address: _asString(j['address']),
        port: _asInt(j['port']),
        credential: _asString(j['credential']),
        extra: _asString(j['extra']),
        network: _asString(j['network']),
        security: _asString(j['security']),
        sni: _asString(j['sni']),
        alpn: _asString(j['alpn']),
        fingerprint: _asString(j['fingerprint']),
        publicKey: _asString(j['publicKey']),
        shortId: _asString(j['shortId']),
        spiderX: _asString(j['spiderX']),
        path: _asString(j['path']),
        host: _asString(j['host']),
        serviceName: _asString(j['serviceName']),
        obfsPassword: _asString(j['obfsPassword']),
        allowInsecure: _asBool(j['allowInsecure']),
        rawUrl: _asString(j['rawUrl']),
        json: _asString(j['json']),
        flag: _asString(j['flag']),
      );

  bool get isDirect => protocol == 'FREEDOM';

  String get displayName {
    switch (protocol) {
      case 'VLESS':
        return 'VLESS';
      case 'VMESS':
        return 'VMess';
      case 'TROJAN':
        return 'Trojan';
      case 'SHADOWSOCKS':
        return 'Shadowsocks';
      case 'SOCKS':
        return 'SOCKS';
      case 'HYSTERIA2':
        return 'Hysteria2';
      case 'FREEDOM':
        return 'Freedom';
      default:
        return '?';
    }
  }

  String get endpoint => isDirect ? 'direct' : '$address:$port';

  static bool _isRegional(int r) => r >= 0x1F1E6 && r <= 0x1F1FF;

  static String extractFlag(String raw) {
    final runes = raw.runes.toList();
    for (var i = 0; i + 1 < runes.length; i++) {
      if (_isRegional(runes[i]) && _isRegional(runes[i + 1])) {
        return String.fromCharCodes(runes.sublist(i, i + 2));
      }
    }
    return '';
  }

  static String removeFlag(String raw) {
    final runes = raw.runes.toList();
    final b = StringBuffer();
    for (var i = 0; i < runes.length;) {
      if (i + 1 < runes.length && _isRegional(runes[i]) && _isRegional(runes[i + 1])) {
        i += 2;
        continue;
      }
      b.writeCharCode(runes[i]);
      i++;
    }
    var out = b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    out = out.replaceAll(RegExp(r'^[-|·—–:_ ]+|[-|·—–:_ ]+$'), '').trim();
    return out.replaceAll(RegExp(r'\s+'), ' ');
  }

  String get flagEmoji {
    if (flag.trim().isNotEmpty) return flag;
    return extractFlag(name);
  }

  String get nameWithoutFlag => removeFlag(name);

  String get transport {
    if (isDirect) return 'direct';
    final net = network.isEmpty ? 'tcp' : network;
    if (security.isEmpty || security == 'none') return net;
    return '$net / $security';
  }
}

class Subscription {
  Subscription({
    this.id = '',
    this.title = '',
    this.description = '',
    this.usedBytes,
    this.trafficLimitBytes,
    this.expireAtMillis,
    this.servers = const [],
    this.selectedServerId = '',
    this.json = '',
    this.url = '',
    this.lastUpdateMillis = 0,
  });

  final String id;
  final String title;
  final String description;
  final int? usedBytes;
  final int? trafficLimitBytes;
  final int? expireAtMillis;
  final List<Server> servers;
  final String selectedServerId;
  final String json;
  final String url;
  final int lastUpdateMillis;

  bool get isJson => json.trim().isNotEmpty;
  bool get isServersProfile => id == 'local';

  factory Subscription.fromJson(Map<String, dynamic> j) => Subscription(
        id: _asString(j['id']),
        title: _asString(j['title']),
        description: _asString(j['description']),
        usedBytes: _asIntOrNull(j['usedBytes']),
        trafficLimitBytes: _asIntOrNull(j['trafficLimitBytes']),
        expireAtMillis: _asIntOrNull(j['expireAtMillis']),
        servers: (j['servers'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Server.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        selectedServerId: _asString(j['selectedServerId']),
        json: _asString(j['json']),
        url: _asString(j['url']),
        lastUpdateMillis: _asInt(j['lastUpdateMillis']),
      );

  Server? get selectedServer {
    for (final s in servers) {
      if (s.id == selectedServerId) return s;
    }
    return servers.isNotEmpty ? servers.first : null;
  }
}

class FragmentOptions {
  FragmentOptions({this.enabled = false, this.packets = 'tlshello', this.length = '100-200', this.interval = '10-20'});
  final bool enabled;
  final String packets;
  final String length;
  final String interval;

  factory FragmentOptions.fromJson(Map<String, dynamic>? j) {
    j ??= const {};
    return FragmentOptions(
      enabled: _asBool(j['enabled']),
      packets: _asString(j['packets'], 'tlshello'),
      length: _asString(j['length'], '100-200'),
      interval: _asString(j['interval'], '10-20'),
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'packets': packets,
        'length': length,
        'interval': interval,
      };
}

class MuxOptions {
  MuxOptions({this.enabled = false, this.concurrency = 8, this.xudpConcurrency = 16});
  final bool enabled;
  final int concurrency;
  final int xudpConcurrency;

  factory MuxOptions.fromJson(Map<String, dynamic>? j) {
    j ??= const {};
    return MuxOptions(
      enabled: _asBool(j['enabled']),
      concurrency: _asInt(j['concurrency'], 8),
      xudpConcurrency: _asInt(j['xudpConcurrency'], 16),
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'concurrency': concurrency,
        'xudpConcurrency': xudpConcurrency,
      };
}

class NetworkOptions {
  NetworkOptions({
    this.mtu = 1500,
    this.ipType = 'auto',
    FragmentOptions? fragment,
    MuxOptions? mux,
    this.idleTimeoutSec = 300,
    this.excludedRoutes = '',
  })  : fragment = fragment ?? FragmentOptions(),
        mux = mux ?? MuxOptions();

  final int mtu;
  final String ipType;
  final FragmentOptions fragment;
  final MuxOptions mux;
  final int idleTimeoutSec;
  final String excludedRoutes;

  factory NetworkOptions.fromJson(Map<String, dynamic>? j) {
    j ??= const {};
    return NetworkOptions(
      mtu: _asInt(j['mtu'], 1500),
      ipType: _asString(j['ipType'], 'auto'),
      fragment: FragmentOptions.fromJson(
          j['fragment'] is Map ? Map<String, dynamic>.from(j['fragment'] as Map) : null),
      mux: MuxOptions.fromJson(
          j['mux'] is Map ? Map<String, dynamic>.from(j['mux'] as Map) : null),
      idleTimeoutSec: _asInt(j['idleTimeoutSec'], 300),
      excludedRoutes: _asString(j['excludedRoutes']),
    );
  }

  Map<String, dynamic> toJson() => {
        'mtu': mtu,
        'ipType': ipType,
        'fragment': fragment.toJson(),
        'mux': mux.toJson(),
        'idleTimeoutSec': idleTimeoutSec,
        'excludedRoutes': excludedRoutes,
      };
}

class Settings {
  Settings({
    this.language = 'auto',
    this.theme = 'system',
    this.fontScale = 1.0,
    this.blockAds = true,
    this.autoConnect = false,
    this.autoConnectOnBoot = false,
    this.killSwitch = false,
    this.connectionMode = 'tun',
    this.pingMethod = 'get',
    this.pingTimeoutMs = 5000,
    this.pingTestUrl = 'https://www.gstatic.com/generate_204',
    NetworkOptions? network,
    this.logRetention = '7d',
    this.subscriptionUserAgent = '',
    this.serverSort = 'subscription',
    this.updateInterval = 'never',
    this.userConfig = '',
  }) : network = network ?? NetworkOptions();

  final String language;
  final String theme;
  final double fontScale;
  final bool blockAds;
  final bool autoConnect;
  final bool autoConnectOnBoot;
  final bool killSwitch;
  final String connectionMode;
  final String pingMethod;
  final int pingTimeoutMs;
  final String pingTestUrl;
  final NetworkOptions network;
  final String logRetention;
  final String subscriptionUserAgent;
  final String serverSort;
  final String updateInterval;
  final String userConfig;

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        language: _asString(j['language'], 'auto'),
        theme: _asString(j['theme'], 'system'),
        fontScale: _asDouble(j['fontScale'], 1.0),
        blockAds: _asBool(j['blockAds'], true),
        autoConnect: _asBool(j['autoConnect']),
        autoConnectOnBoot: _asBool(j['autoConnectOnBoot']),
        killSwitch: _asBool(j['killSwitch']),
        connectionMode: _asString(j['connectionMode'], 'tun'),
        pingMethod: _asString(j['pingMethod'], 'get'),
        pingTimeoutMs: _asInt(j['pingTimeoutMs'], 5000),
        pingTestUrl: _asString(j['pingTestUrl'], 'https://www.gstatic.com/generate_204'),
        network: NetworkOptions.fromJson(
            j['network'] is Map ? Map<String, dynamic>.from(j['network'] as Map) : null),
        logRetention: _asString(j['logRetention'], '7d'),
        subscriptionUserAgent: _asString(j['subscriptionUserAgent']),
        serverSort: _asString(j['serverSort'], 'subscription'),
        updateInterval: _asString(j['updateInterval'], 'never'),
        userConfig: _asString(j['userConfig']),
      );

  Map<String, dynamic> toJson() => {
        'language': language,
        'theme': theme,
        'fontScale': fontScale,
        'blockAds': blockAds,
        'autoConnect': autoConnect,
        'autoConnectOnBoot': autoConnectOnBoot,
        'killSwitch': killSwitch,
        'connectionMode': connectionMode,
        'pingMethod': pingMethod,
        'pingTimeoutMs': pingTimeoutMs,
        'pingTestUrl': pingTestUrl,
        'network': network.toJson(),
        'logRetention': logRetention,
        'subscriptionUserAgent': subscriptionUserAgent,
        'serverSort': serverSort,
        'updateInterval': updateInterval,
        if (userConfig.isNotEmpty) 'userConfig': userConfig,
      };

  Settings copyWith({
    String? language,
    String? theme,
    double? fontScale,
    bool? blockAds,
    bool? autoConnect,
    bool? autoConnectOnBoot,
    bool? killSwitch,
    String? connectionMode,
    String? pingMethod,
    int? pingTimeoutMs,
    String? pingTestUrl,
    NetworkOptions? network,
    String? logRetention,
    String? subscriptionUserAgent,
    String? serverSort,
    String? updateInterval,
  }) =>
      Settings(
        language: language ?? this.language,
        theme: theme ?? this.theme,
        fontScale: fontScale ?? this.fontScale,
        blockAds: blockAds ?? this.blockAds,
        autoConnect: autoConnect ?? this.autoConnect,
        autoConnectOnBoot: autoConnectOnBoot ?? this.autoConnectOnBoot,
        killSwitch: killSwitch ?? this.killSwitch,
        connectionMode: connectionMode ?? this.connectionMode,
        pingMethod: pingMethod ?? this.pingMethod,
        pingTimeoutMs: pingTimeoutMs ?? this.pingTimeoutMs,
        pingTestUrl: pingTestUrl ?? this.pingTestUrl,
        network: network ?? this.network,
        logRetention: logRetention ?? this.logRetention,
        subscriptionUserAgent: subscriptionUserAgent ?? this.subscriptionUserAgent,
        serverSort: serverSort ?? this.serverSort,
        updateInterval: updateInterval ?? this.updateInterval,
        userConfig: userConfig,
      );
}

class PingState {
  PingState({required this.state, this.millis = 0, this.reason = ''});
  final String state;
  final int millis;
  final String reason;

  bool get inProgress => state == 'in_progress';
  bool get ok => state == 'ok';
  bool get failed => state == 'failed';

  factory PingState.fromJson(Map<String, dynamic> j) => PingState(
        state: _asString(j['state']),
        millis: _asInt(j['millis']),
        reason: _asString(j['reason']),
      );
}

class VpnStatus {
  VpnStatus({this.state = 'stopped', this.message = ''});
  final String state;
  final String message;

  bool get stopped => state == 'stopped';
  bool get starting => state == 'starting';
  bool get running => state == 'running';
  bool get error => state == 'error';

  factory VpnStatus.fromJson(Map<String, dynamic>? j) => VpnStatus(
        state: _asString(j?['state'], 'stopped'),
        message: _asString(j?['message']),
      );
}

class Traffic {
  Traffic({this.rx = 0, this.tx = 0});
  final int rx;
  final int tx;

  factory Traffic.fromJson(Map<String, dynamic>? j) => Traffic(
        rx: _asInt(j?['rx']),
        tx: _asInt(j?['tx']),
      );
}

class ImportResult {
  ImportResult({
    this.ok = false,
    this.reason = '',
    this.subscription,
    this.created = false,
    this.serversCount = 0,
    this.serversAdded = 0,
  });

  final bool ok;
  final String reason;
  final Subscription? subscription;
  final bool created;
  final int serversCount;
  final int serversAdded;

  factory ImportResult.fromJson(Map<String, dynamic> j) => ImportResult(
        ok: _asBool(j['ok']),
        reason: _asString(j['reason']),
        subscription: j['subscription'] is Map
            ? Subscription.fromJson(Map<String, dynamic>.from(j['subscription'] as Map))
            : null,
        created: _asBool(j['created']),
        serversCount: _asInt(j['serversCount']),
        serversAdded: _asInt(j['serversAdded']),
      );
}

class SharedImportResult {
  SharedImportResult({
    this.recognized = false,
    this.subscriptionsAdded = 0,
    this.serversAdded = 0,
    this.failed = 0,
  });
  final bool recognized;
  final int subscriptionsAdded;
  final int serversAdded;
  final int failed;

  factory SharedImportResult.fromJson(Map<String, dynamic> j) => SharedImportResult(
        recognized: _asBool(j['recognized']),
        subscriptionsAdded: _asInt(j['subscriptionsAdded']),
        serversAdded: _asInt(j['serversAdded']),
        failed: _asInt(j['failed']),
      );
}

class LogEntry {
  LogEntry({this.severity, required this.text});
  final String? severity;
  final String text;

  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(
        severity: j['severity'] == null ? null : _asString(j['severity']),
        text: _asString(j['text']),
      );
}

class AppInfo {
  AppInfo({this.version = '', this.coreVersion = '', this.platform = '', this.arch = '', this.dataDir = ''});
  final String version;
  final String coreVersion;
  final String platform;
  final String arch;
  final String dataDir;

  factory AppInfo.fromJson(Map<String, dynamic> j) => AppInfo(
        version: _asString(j['version']),
        coreVersion: _asString(j['coreVersion']),
        platform: _asString(j['platform']),
        arch: _asString(j['arch']),
        dataDir: _asString(j['dataDir']),
      );
}
