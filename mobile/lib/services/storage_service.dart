import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../models/user_model.dart';

class StorageService {
  static const String _keyServerHost = 'agrismart_server_host';
  static const String _keyServerPort = 'agrismart_server_port';
  static const String _keyAuthToken = 'agrismart_auth_token';
  static const String _keySessionId = 'agrismart_session_id';
  static const String _keyUserData = 'agrismart_user_data';
  static const String _keyAccessPin = 'agrismart_access_pin';
  static const String _keyLastActivity = 'agrismart_last_activity_ms';

  // Configuración de servidor
  Future<void> saveServerConfig(String host, int port) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyServerHost, host.trim());
    await prefs.setInt(_keyServerPort, port);
  }

  Future<Map<String, dynamic>> loadServerConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final host = prefs.getString(_keyServerHost) ?? AppConfig.defaultHost;
    final port = prefs.getInt(_keyServerPort) ?? AppConfig.defaultPort;
    return {
      'host': host,
      'port': port,
    };
  }

  // Token de autenticación y sesión
  Future<void> saveAuthSession({
    required String token,
    required String sessionId,
    required UserModel user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAuthToken, token);
    await prefs.setString(_keySessionId, sessionId);
    await prefs.setString(_keyUserData, jsonEncode(user.toJson()));
    await updateLastActivity();
  }

  Future<String?> getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAuthToken);
  }

  Future<String?> getSessionId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keySessionId);
  }

  Future<UserModel?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUserData);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAuthSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAuthToken);
    await prefs.remove(_keySessionId);
    await prefs.remove(_keyUserData);
    await prefs.remove(_keyAccessPin);
    await prefs.remove(_keyLastActivity);
  }

  // PIN de 6 dígitos
  Future<void> saveAccessPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAccessPin, pin.trim());
  }

  Future<String?> getAccessPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAccessPin);
  }

  Future<bool> hasAccessPin() async {
    final pin = await getAccessPin();
    return pin != null && pin.trim().length == 6;
  }

  // Control de inactividad de 2 minutos
  Future<void> updateLastActivity() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastActivity, DateTime.now().millisecondsSinceEpoch);
  }

  Future<int?> getLastActivity() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyLastActivity);
  }
}
