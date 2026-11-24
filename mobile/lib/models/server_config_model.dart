enum ConnectionStateEnum {
  connected,
  disconnected,
  testing,
}

class ServerConfigModel {
  final String host;
  final int port;
  final ConnectionStateEnum state;
  final int? latencyMs;
  final String? lastError;
  final String? databaseName;

  ServerConfigModel({
    required this.host,
    required this.port,
    this.state = ConnectionStateEnum.disconnected,
    this.latencyMs,
    this.lastError,
    this.databaseName,
  });

  String get baseUrl => 'http://$host:$port';

  ServerConfigModel copyWith({
    String? host,
    int? port,
    ConnectionStateEnum? state,
    int? latencyMs,
    String? lastError,
    String? databaseName,
  }) {
    return ServerConfigModel(
      host: host ?? this.host,
      port: port ?? this.port,
      state: state ?? this.state,
      latencyMs: latencyMs ?? this.latencyMs,
      lastError: lastError,
      databaseName: databaseName ?? this.databaseName,
    );
  }
}
