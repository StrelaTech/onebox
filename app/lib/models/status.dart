import 'json_utils.dart';

class PingState {
  PingState({required this.state, this.millis = 0, this.reason = ''});
  final String state;
  final int millis;
  final String reason;

  bool get inProgress => state == 'in_progress';
  bool get ok => state == 'ok';
  bool get failed => state == 'failed';

  factory PingState.fromJson(Map<String, dynamic> j) => PingState(
        state: asString(j['state']),
        millis: asInt(j['millis']),
        reason: asString(j['reason']),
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
        state: asString(j?['state'], 'stopped'),
        message: asString(j?['message']),
      );
}

class Traffic {
  Traffic({this.rx = 0, this.tx = 0});
  final int rx;
  final int tx;

  factory Traffic.fromJson(Map<String, dynamic>? j) => Traffic(
        rx: asInt(j?['rx']),
        tx: asInt(j?['tx']),
      );
}
