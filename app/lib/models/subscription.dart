import 'json_utils.dart';
import 'server.dart';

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
    this.supportUrl = '',
    this.webPageUrl = '',
    this.updateIntervalHrs,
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
  final String supportUrl;
  final String webPageUrl;
  final int? updateIntervalHrs;
  final int lastUpdateMillis;

  bool get isJson => json.trim().isNotEmpty;
  bool get isServersProfile => id == 'local';

  factory Subscription.fromJson(Map<String, dynamic> j) => Subscription(
        id: asString(j['id']),
        title: asString(j['title']),
        description: asString(j['description']),
        usedBytes: asIntOrNull(j['usedBytes']),
        trafficLimitBytes: asIntOrNull(j['trafficLimitBytes']),
        expireAtMillis: asIntOrNull(j['expireAtMillis']),
        servers: (j['servers'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Server.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        selectedServerId: asString(j['selectedServerId']),
        json: asString(j['json']),
        url: asString(j['url']),
        supportUrl: asString(j['supportUrl']),
        webPageUrl: asString(j['webPageUrl']),
        updateIntervalHrs: asIntOrNull(j['updateIntervalHrs']),
        lastUpdateMillis: asInt(j['lastUpdateMillis']),
      );

  Server? get selectedServer {
    for (final s in servers) {
      if (s.id == selectedServerId) return s;
    }
    return servers.isNotEmpty ? servers.first : null;
  }
}
