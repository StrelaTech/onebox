import 'json_utils.dart';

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
        id: asString(j['id']),
        name: asString(j['name']),
        protocol: asString(j['protocol'], 'UNKNOWN'),
        address: asString(j['address']),
        port: asInt(j['port']),
        credential: asString(j['credential']),
        extra: asString(j['extra']),
        network: asString(j['network']),
        security: asString(j['security']),
        sni: asString(j['sni']),
        alpn: asString(j['alpn']),
        fingerprint: asString(j['fingerprint']),
        publicKey: asString(j['publicKey']),
        shortId: asString(j['shortId']),
        spiderX: asString(j['spiderX']),
        path: asString(j['path']),
        host: asString(j['host']),
        serviceName: asString(j['serviceName']),
        obfsPassword: asString(j['obfsPassword']),
        allowInsecure: asBool(j['allowInsecure']),
        rawUrl: asString(j['rawUrl']),
        json: asString(j['json']),
        flag: asString(j['flag']),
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
