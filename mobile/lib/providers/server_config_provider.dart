import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../models/server_config_model.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';

class ServerConfigProvider extends ChangeNotifier {
  final StorageService _storageService;
  late ApiService _apiService;

  ServerConfigModel _config = ServerConfigModel(
    host: AppConfig.defaultHost,
    port: AppConfig.defaultPort,
  );

  ServerConfigProvider(this._storageService) {
    _apiService = ApiService(host: _config.host, port: _config.port);
    loadConfig();
  }

  ServerConfigModel get config => _config;
  ApiService get apiService => _apiService;
  bool get isConnected => _config.state == ConnectionStateEnum.connected;

  Future<void> loadConfig() async {
    final data = await _storageService.loadServerConfig();
    _config = _config.copyWith(
      host: data['host'] as String,
      port: data['port'] as int,
    );
    _apiService.updateBaseUrl(_config.host, _config.port);
    notifyListeners();
    await testConnection();
  }

  Future<bool> updateConfig(String host, int port) async {
    _config = _config.copyWith(
      host: host.trim(),
      port: port,
      state: ConnectionStateEnum.testing,
      lastError: null,
    );
    notifyListeners();

    _apiService.updateBaseUrl(host, port);
    await _storageService.saveServerConfig(host, port);

    return await testConnection();
  }

  Future<bool> testConnection() async {
    _config = _config.copyWith(
      state: ConnectionStateEnum.testing,
      lastError: null,
    );
    notifyListeners();

    try {
      final res = await _apiService.testConnection();
      final latency = res['latency_ms'] as int?;
      final dbName = res['database']?['name'] as String?;

      _config = _config.copyWith(
        state: ConnectionStateEnum.connected,
        latencyMs: latency,
        databaseName: dbName,
        lastError: null,
      );
      notifyListeners();
      return true;
    } catch (e) {
      final errMsg = _apiService.handleError(e);
      _config = _config.copyWith(
        state: ConnectionStateEnum.disconnected,
        lastError: errMsg,
        latencyMs: null,
      );
      notifyListeners();
      return false;
    }
  }
}
