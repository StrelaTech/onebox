import 'json_utils.dart';

class FragmentOptions {
  FragmentOptions({
    this.enabled = false,
    this.packets = 'tlshello',
    this.length = '100-200',
    this.interval = '10-20',
  });
  final bool enabled;
  final String packets;
  final String length;
  final String interval;

  factory FragmentOptions.fromJson(Map<String, dynamic>? j) {
    j ??= const {};
    return FragmentOptions(
      enabled: asBool(j['enabled']),
      packets: asString(j['packets'], 'tlshello'),
      length: asString(j['length'], '100-200'),
      interval: asString(j['interval'], '10-20'),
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
  MuxOptions({
    this.enabled = false,
    this.concurrency = 8,
    this.xudpConcurrency = 16,
  });
  final bool enabled;
  final int concurrency;
  final int xudpConcurrency;

  factory MuxOptions.fromJson(Map<String, dynamic>? j) {
    j ??= const {};
    return MuxOptions(
      enabled: asBool(j['enabled']),
      concurrency: asInt(j['concurrency'], 8),
      xudpConcurrency: asInt(j['xudpConcurrency'], 16),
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
    this.directDomains = '',
    this.proxyDomains = '',
    this.proxyIps = '',
    this.directApps = const [],
    this.proxyApps = const [],
  }) : fragment = fragment ?? FragmentOptions(),
       mux = mux ?? MuxOptions();

  final int mtu;
  final String ipType;
  final FragmentOptions fragment;
  final MuxOptions mux;
  final int idleTimeoutSec;
  final String excludedRoutes;
  final String directDomains;
  final String proxyDomains;
  final String proxyIps;
  final List<String> directApps;
  final List<String> proxyApps;

  factory NetworkOptions.fromJson(Map<String, dynamic>? j) {
    j ??= const {};
    return NetworkOptions(
      mtu: asInt(j['mtu'], 1500),
      ipType: asString(j['ipType'], 'auto'),
      fragment: FragmentOptions.fromJson(
        j['fragment'] is Map
            ? Map<String, dynamic>.from(j['fragment'] as Map)
            : null,
      ),
      mux: MuxOptions.fromJson(
        j['mux'] is Map ? Map<String, dynamic>.from(j['mux'] as Map) : null,
      ),
      idleTimeoutSec: asInt(j['idleTimeoutSec'], 300),
      excludedRoutes: asString(j['excludedRoutes']),
      directDomains: asString(j['directDomains']),
      proxyDomains: asString(j['proxyDomains']),
      proxyIps: asString(j['proxyIps']),
      directApps: _stringList(j['directApps']),
      proxyApps: _stringList(j['proxyApps']),
    );
  }

  Map<String, dynamic> toJson() => {
    'mtu': mtu,
    'ipType': ipType,
    'fragment': fragment.toJson(),
    'mux': mux.toJson(),
    'idleTimeoutSec': idleTimeoutSec,
    'excludedRoutes': excludedRoutes,
    'directDomains': directDomains,
    'proxyDomains': proxyDomains,
    'proxyIps': proxyIps,
    'directApps': directApps,
    'proxyApps': proxyApps,
  };

  NetworkOptions copyWith({
    int? mtu,
    String? ipType,
    FragmentOptions? fragment,
    MuxOptions? mux,
    int? idleTimeoutSec,
    String? excludedRoutes,
    String? directDomains,
    String? proxyDomains,
    String? proxyIps,
    List<String>? directApps,
    List<String>? proxyApps,
  }) => NetworkOptions(
    mtu: mtu ?? this.mtu,
    ipType: ipType ?? this.ipType,
    fragment: fragment ?? this.fragment,
    mux: mux ?? this.mux,
    idleTimeoutSec: idleTimeoutSec ?? this.idleTimeoutSec,
    excludedRoutes: excludedRoutes ?? this.excludedRoutes,
    directDomains: directDomains ?? this.directDomains,
    proxyDomains: proxyDomains ?? this.proxyDomains,
    proxyIps: proxyIps ?? this.proxyIps,
    directApps: directApps ?? this.directApps,
    proxyApps: proxyApps ?? this.proxyApps,
  );
}

List<String> _stringList(dynamic v) {
  if (v is! List) return const [];
  return v.map((e) => '$e'.trim()).where((e) => e.isNotEmpty).toList();
}

class GeoIPSource {
  const GeoIPSource({required this.id, required this.name, required this.url});
  final String id;
  final String name;
  final String url;

  factory GeoIPSource.fromJson(Map<String, dynamic> j) => GeoIPSource(
    id: asString(j['id']),
    name: asString(j['name']),
    url: asString(j['url']),
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'url': url};
}

List<GeoIPSource> _geoipList(dynamic v) {
  if (v is! List) return const [];
  final out = <GeoIPSource>[];
  final seenUrls = <String>{};
  for (final e in v) {
    if (e is! Map) continue;
    final src = GeoIPSource.fromJson(Map<String, dynamic>.from(e));
    if (src.url.trim().isEmpty || !seenUrls.add(src.url.trim())) continue;
    out.add(
      GeoIPSource(
        id: src.id.trim(),
        name: src.name.trim().isEmpty ? src.url.trim() : src.name.trim(),
        url: src.url.trim(),
      ),
    );
  }
  return out;
}

class Settings {
  Settings({
    this.language = 'auto',
    this.theme = 'system',
    this.fontScale = 1.0,
    this.animations = true,
    this.simplifiedBottomBar = false,
    this.blockAds = true,
    this.autoConnect = false,
    this.autoConnectOnBoot = false,
    this.killSwitch = false,
    this.connectionMode = 'tun',
    this.pingMethod = 'get',
    this.pingHttpMode = 'default',
    this.pingTimeoutMs = 5000,
    this.pingTestUrl = 'https://www.gstatic.com/generate_204',
    NetworkOptions? network,
    this.logRetention = '7d',
    this.subscriptionUserAgent = '',
    this.happMode = true,
    this.serverSort = 'subscription',
    this.updateInterval = '6h',
    this.autoSelectServer = true,
    this.onlySubscriptionId = '',
    this.excludedSubscriptions = const [],
    this.excludedServers = const [],
    this.sendHwid = true,
    this.ignoredMetadata = const [],
    this.geoipProvider = 'v2fly',
    this.geoipCustom = const [],
    this.geositeProvider = 'loyalsoldier',
    this.geositeCustom = const [],
    this.userConfig = '',
  }) : network = network ?? NetworkOptions();

  final String language;
  final String theme;
  final double fontScale;
  final bool animations;
  final bool simplifiedBottomBar;
  final bool blockAds;
  final bool autoConnect;
  final bool autoConnectOnBoot;
  final bool killSwitch;
  final String connectionMode;
  final String pingMethod;
  final String pingHttpMode;
  final int pingTimeoutMs;
  final String pingTestUrl;
  final NetworkOptions network;
  final String logRetention;
  final String subscriptionUserAgent;
  final bool happMode;
  final String serverSort;
  final String updateInterval;
  final bool autoSelectServer;
  final String onlySubscriptionId;
  final List<String> excludedSubscriptions;
  final List<String> excludedServers;
  final bool sendHwid;
  final List<String> ignoredMetadata;
  final String geoipProvider;
  final List<GeoIPSource> geoipCustom;
  final String geositeProvider;
  final List<GeoIPSource> geositeCustom;
  final String userConfig;

  bool ignoresMetadata(String key) => ignoredMetadata.contains(key);

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    language: asString(j['language'], 'auto'),
    theme: asString(j['theme'], 'system'),
    fontScale: asDouble(j['fontScale'], 1.0),
    animations: asBool(j['animations'], true),
    simplifiedBottomBar: asBool(j['simplifiedBottomBar']),
    blockAds: asBool(j['blockAds'], true),
    autoConnect: asBool(j['autoConnect']),
    autoConnectOnBoot: asBool(j['autoConnectOnBoot']),
    killSwitch: asBool(j['killSwitch']),
    connectionMode: asString(j['connectionMode'], 'tun'),
    pingMethod: asString(j['pingMethod'], 'get'),
    pingHttpMode: asString(j['pingHttpMode'], 'default'),
    pingTimeoutMs: asInt(j['pingTimeoutMs'], 5000),
    pingTestUrl: asString(
      j['pingTestUrl'],
      'https://www.gstatic.com/generate_204',
    ),
    network: NetworkOptions.fromJson(
      j['network'] is Map
          ? Map<String, dynamic>.from(j['network'] as Map)
          : null,
    ),
    logRetention: asString(j['logRetention'], '7d'),
    subscriptionUserAgent: asString(j['subscriptionUserAgent']),
    happMode: asBool(j['happMode'], true),
    serverSort: asString(j['serverSort'], 'subscription'),
    updateInterval: asString(j['updateInterval'], '6h'),
    autoSelectServer: asBool(j['autoSelectServer'], true),
    onlySubscriptionId: asString(j['onlySubscriptionId']),
    excludedSubscriptions: _stringList(j['excludedSubscriptions']),
    excludedServers: _stringList(j['excludedServers']),
    sendHwid: asBool(j['sendHwid'], true) || asBool(j['happMode'], true),
    ignoredMetadata: _stringList(j['ignoredMetadata']),
    geoipProvider: asString(j['geoipProvider'], 'v2fly'),
    geoipCustom: _geoipList(j['geoipCustom']),
    geositeProvider: asString(j['geositeProvider'], 'loyalsoldier'),
    geositeCustom: _geoipList(j['geositeCustom']),
    userConfig: asString(j['userConfig']),
  );

  Map<String, dynamic> toJson() => {
    'language': language,
    'theme': theme,
    'fontScale': fontScale,
    'animations': animations,
    'simplifiedBottomBar': simplifiedBottomBar,
    'blockAds': blockAds,
    'autoConnect': autoConnect,
    'autoConnectOnBoot': autoConnectOnBoot,
    'killSwitch': killSwitch,
    'connectionMode': connectionMode,
    'pingMethod': pingMethod,
    'pingHttpMode': pingHttpMode,
    'pingTimeoutMs': pingTimeoutMs,
    'pingTestUrl': pingTestUrl,
    'network': network.toJson(),
    'logRetention': logRetention,
    'subscriptionUserAgent': subscriptionUserAgent,
    'happMode': happMode,
    'serverSort': serverSort,
    'updateInterval': updateInterval,
    'autoSelectServer': autoSelectServer,
    'onlySubscriptionId': onlySubscriptionId,
    'excludedSubscriptions': excludedSubscriptions,
    'excludedServers': excludedServers,
    'sendHwid': sendHwid || happMode,
    'ignoredMetadata': ignoredMetadata,
    'geoipProvider': geoipProvider,
    'geoipCustom': geoipCustom.map((e) => e.toJson()).toList(),
    'geositeProvider': geositeProvider,
    'geositeCustom': geositeCustom.map((e) => e.toJson()).toList(),
    if (userConfig.isNotEmpty) 'userConfig': userConfig,
  };

  Settings copyWith({
    String? language,
    String? theme,
    double? fontScale,
    bool? animations,
    bool? simplifiedBottomBar,
    bool? blockAds,
    bool? autoConnect,
    bool? autoConnectOnBoot,
    bool? killSwitch,
    String? connectionMode,
    String? pingMethod,
    String? pingHttpMode,
    int? pingTimeoutMs,
    String? pingTestUrl,
    NetworkOptions? network,
    String? logRetention,
    String? subscriptionUserAgent,
    bool? happMode,
    String? serverSort,
    String? updateInterval,
    bool? autoSelectServer,
    String? onlySubscriptionId,
    List<String>? excludedSubscriptions,
    List<String>? excludedServers,
    bool? sendHwid,
    List<String>? ignoredMetadata,
    String? geoipProvider,
    List<GeoIPSource>? geoipCustom,
    String? geositeProvider,
    List<GeoIPSource>? geositeCustom,
  }) => Settings(
    language: language ?? this.language,
    theme: theme ?? this.theme,
    fontScale: fontScale ?? this.fontScale,
    animations: animations ?? this.animations,
    simplifiedBottomBar: simplifiedBottomBar ?? this.simplifiedBottomBar,
    blockAds: blockAds ?? this.blockAds,
    autoConnect: autoConnect ?? this.autoConnect,
    autoConnectOnBoot: autoConnectOnBoot ?? this.autoConnectOnBoot,
    killSwitch: killSwitch ?? this.killSwitch,
    connectionMode: connectionMode ?? this.connectionMode,
    pingMethod: pingMethod ?? this.pingMethod,
    pingHttpMode: pingHttpMode ?? this.pingHttpMode,
    pingTimeoutMs: pingTimeoutMs ?? this.pingTimeoutMs,
    pingTestUrl: pingTestUrl ?? this.pingTestUrl,
    network: network ?? this.network,
    logRetention: logRetention ?? this.logRetention,
    subscriptionUserAgent: subscriptionUserAgent ?? this.subscriptionUserAgent,
    happMode: happMode ?? this.happMode,
    serverSort: serverSort ?? this.serverSort,
    updateInterval: updateInterval ?? this.updateInterval,
    autoSelectServer: autoSelectServer ?? this.autoSelectServer,
    onlySubscriptionId: onlySubscriptionId ?? this.onlySubscriptionId,
    excludedSubscriptions: excludedSubscriptions ?? this.excludedSubscriptions,
    excludedServers: excludedServers ?? this.excludedServers,
    sendHwid: sendHwid ?? this.sendHwid,
    ignoredMetadata: ignoredMetadata ?? this.ignoredMetadata,
    geoipProvider: geoipProvider ?? this.geoipProvider,
    geoipCustom: geoipCustom ?? this.geoipCustom,
    geositeProvider: geositeProvider ?? this.geositeProvider,
    geositeCustom: geositeCustom ?? this.geositeCustom,
    userConfig: userConfig,
  );
}
