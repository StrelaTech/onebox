import 'json_utils.dart';
import 'subscription.dart';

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
        ok: asBool(j['ok']),
        reason: asString(j['reason']),
        subscription: j['subscription'] is Map
            ? Subscription.fromJson(Map<String, dynamic>.from(j['subscription'] as Map))
            : null,
        created: asBool(j['created']),
        serversCount: asInt(j['serversCount']),
        serversAdded: asInt(j['serversAdded']),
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
        recognized: asBool(j['recognized']),
        subscriptionsAdded: asInt(j['subscriptionsAdded']),
        serversAdded: asInt(j['serversAdded']),
        failed: asInt(j['failed']),
      );
}

class LogEntry {
  LogEntry({this.severity, required this.text});
  final String? severity;
  final String text;

  factory LogEntry.fromJson(Map<String, dynamic> j) => LogEntry(
        severity: j['severity'] == null ? null : asString(j['severity']),
        text: asString(j['text']),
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
        version: asString(j['version']),
        coreVersion: asString(j['coreVersion']),
        platform: asString(j['platform']),
        arch: asString(j['arch']),
        dataDir: asString(j['dataDir']),
      );
}
