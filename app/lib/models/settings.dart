import 'json_utils.dart';

class FragmentOptions {
  FragmentOptions({this.enabled = false, this.packets = 'tlshello', this.length = '100-200', this.interval = '10-20'});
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
  MuxOptions({this.enabled = false, this.concurrency = 8, this.xudpConcurrency = 16});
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
      mtu: asInt(j['mtu'], 1500),
      ipType: asString(j['ipType'], 'auto'),
      fragment: FragmentOptions.fromJson(
          j['fragment'] is Map ? Map<String, dynamic>.from(j['fragment'] as Map) : null),
      mux: MuxOptions.fromJson(
          j['mux'] is Map ? Map<String, dynamic>.from(j['mux'] as Map) : null),
      idleTimeoutSec: asInt(j['idleTimeoutSec'], 300),
      excludedRoutes: asString(j['excludedRoutes']),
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
    this.animations = true,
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
    this.happMode = true,
    this.serverSort = 'subscription',
    this.updateInterval = 'never',
    this.userConfig = '',
  }) : network = network ?? NetworkOptions();

  final String language;
  final String theme;
  final double fontScale;
  final bool animations;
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
  final bool happMode;
  final String serverSort;
  final String updateInterval;
  final String userConfig;

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
        language: asString(j['language'], 'auto'),
        theme: asString(j['theme'], 'system'),
        fontScale: asDouble(j['fontScale'], 1.0),
        animations: asBool(j['animations'], true),
        blockAds: asBool(j['blockAds'], true),
        autoConnect: asBool(j['autoConnect']),
        autoConnectOnBoot: asBool(j['autoConnectOnBoot']),
        killSwitch: asBool(j['killSwitch']),
        connectionMode: asString(j['connectionMode'], 'tun'),
        pingMethod: asString(j['pingMethod'], 'get'),
        pingTimeoutMs: asInt(j['pingTimeoutMs'], 5000),
        pingTestUrl: asString(j['pingTestUrl'], 'https://www.gstatic.com/generate_204'),
        network: NetworkOptions.fromJson(
            j['network'] is Map ? Map<String, dynamic>.from(j['network'] as Map) : null),
        logRetention: asString(j['logRetention'], '7d'),
        subscriptionUserAgent: asString(j['subscriptionUserAgent']),
        happMode: asBool(j['happMode'], true),
        serverSort: asString(j['serverSort'], 'subscription'),
        updateInterval: asString(j['updateInterval'], 'never'),
        userConfig: asString(j['userConfig']),
      );

  Map<String, dynamic> toJson() => {
        'language': language,
        'theme': theme,
        'fontScale': fontScale,
        'animations': animations,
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
        'happMode': happMode,
        'serverSort': serverSort,
        'updateInterval': updateInterval,
        if (userConfig.isNotEmpty) 'userConfig': userConfig,
      };

  Settings copyWith({
    String? language,
    String? theme,
    double? fontScale,
    bool? animations,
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
    bool? happMode,
    String? serverSort,
    String? updateInterval,
  }) =>
      Settings(
        language: language ?? this.language,
        theme: theme ?? this.theme,
        fontScale: fontScale ?? this.fontScale,
        animations: animations ?? this.animations,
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
        happMode: happMode ?? this.happMode,
        serverSort: serverSort ?? this.serverSort,
        updateInterval: updateInterval ?? this.updateInterval,
        userConfig: userConfig,
      );
}
