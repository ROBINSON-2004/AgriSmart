import 'dart:async';
import 'package:dio/dio.dart';
import '../config/api_endpoints.dart';
import '../config/app_config.dart';

class ApiService {
  late Dio _dio;
  String _baseUrl;
  String? _authToken;
  void Function(String message)? onSessionInvalidated;

  ApiService({required String host, required int port, String? authToken})
      : _baseUrl = 'http://$host:$port',
        _authToken = authToken {
    _initDio();
  }

  void _initDio() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        responseType: ResponseType.json,
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (_authToken != null) 'Authorization': 'Bearer $_authToken',
        },
      ),
    );

    // Interceptor para detectar desconexión por sesión concurrente o token inválido
    _dio.interceptors.add(
      InterceptorsWrapper(
        onError: (DioException error, ErrorInterceptorHandler handler) {
          if (error.response?.statusCode == 401) {
            final detail = error.response?.data?['detail'] ?? 'Sesión no autorizada o caducada.';
            onSessionInvalidated?.call(detail.toString());
          }
          return handler.next(error);
        },
      ),
    );
  }

  void updateAuthToken(String? token) {
    _authToken = token;
    if (token != null && token.isNotEmpty) {
      _dio.options.headers['Authorization'] = 'Bearer $token';
    } else {
      _dio.options.headers.remove('Authorization');
    }
  }

  void updateBaseUrl(String host, int port) {
    _baseUrl = 'http://$host:$port';
    _dio.options.baseUrl = _baseUrl;
  }

  String get currentBaseUrl => _baseUrl;

  String handleError(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
          return 'Tiempo de conexión agotado con el servidor Ubuntu. Verifique que esté encendido y en la misma red Wi-Fi.';
        case DioExceptionType.receiveTimeout:
          return 'El servidor tardó demasiado en responder a la solicitud.';
        case DioExceptionType.connectionError:
          return 'No se pudo conectar a $_baseUrl. Compruebe la IP y que el puerto esté abierto.';
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          final detail = error.response?.data?['detail'] ?? error.message;
          return 'Error del servidor ($statusCode): $detail';
        default:
          return 'Error de comunicación de red: ${error.message}';
      }
    }
    return 'Error inesperado: ${error.toString()}';
  }

  // --- AUTENTICACIÓN ---

  Future<Map<String, dynamic>> register({
    required String username,
    required String password,
    String? nombreCompleto,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.authRegister,
      data: {
        'username': username,
        'password': password,
        if (nombreCompleto != null && nombreCompleto.isNotEmpty)
          'nombre_completo': nombreCompleto,
      },
    );
    if (response.statusCode == 201 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al registrar usuario.');
  }

  Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.authLogin,
      data: {
        'username': username,
        'password': password,
      },
    );
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al iniciar sesión.');
  }

  Future<void> logout() async {
    try {
      await _dio.post(ApiEndpoints.authLogout);
    } catch (_) {
      // Ignorar errores al cerrar sesión
    }
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get(ApiEndpoints.authMe);
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al consultar datos de usuario.');
  }

  // Enviar reporte de ubicación GPS del operador
  Future<void> sendLocation({
    required double latitud,
    required double longitud,
    double? precision,
  }) async {
    try {
      await _dio.post(
        ApiEndpoints.locations,
        data: {
          'latitud': latitud,
          'longitud': longitud,
          if (precision != null) 'precision_m': precision,
        },
      );
    } catch (_) {
      // Los fallos en el envío de coordenadas no interrumpen la experiencia del usuario
    }
  }

  // Registrar lectura manual o muestreo en campo
  Future<Map<String, dynamic>> submitManualReading({
    required int idNodo,
    double? latitud,
    double? longitud,
    double? precision,
    double? tempAmbiente,
    double? humedadAmbiente,
    double? tempTermopar,
    double? humedadSuelo,
    double? phAgua,
    double? bateriaVoltaje,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.readingsBase,
      data: {
        'id_nodo': idNodo,
        if (latitud != null) 'latitud': latitud,
        if (longitud != null) 'longitud': longitud,
        if (precision != null) 'precision_m': precision,
        if (tempAmbiente != null) 'temp_ambiente': tempAmbiente,
        if (humedadAmbiente != null) 'humedad_ambiente': humedadAmbiente,
        if (tempTermopar != null) 'temp_termopar': tempTermopar,
        if (humedadSuelo != null) 'humedad_suelo': humedadSuelo,
        if (phAgua != null) 'ph_agua': phAgua,
        if (bateriaVoltaje != null) 'bateria_voltaje': bateriaVoltaje,
      },
    );
    if (response.statusCode == 201 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al registrar lectura de campo.');
  }

  // Comprobar salud y latencia ---
  Future<Map<String, dynamic>> testConnection() async {
    final stopwatch = Stopwatch()..start();
    final response = await _dio.get(ApiEndpoints.health);
    stopwatch.stop();

    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      data['latency_ms'] = stopwatch.elapsedMilliseconds;
      return data;
    }
    throw Exception('Respuesta inesperada al verificar salud.');
  }

  // Nodos
  Future<List<dynamic>> getNodes({int limit = 100, int offset = 0}) async {
    final response = await _dio.get(
      ApiEndpoints.nodes,
      queryParameters: {'limit': limit, 'offset': offset},
    );
    if (response.statusCode == 200 && response.data['nodos'] != null) {
      return response.data['nodos'] as List<dynamic>;
    }
    return [];
  }

  // Última medición
  Future<Map<String, dynamic>?> getLatestReading(int idNodo) async {
    try {
      final response = await _dio.get(ApiEndpoints.latestReading(idNodo));
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        return response.data as Map<String, dynamic>;
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
    return null;
  }

  // Historial de mediciones
  Future<Map<String, dynamic>> getHistoricalReadings(
    int idNodo, {
    int limit = 50,
    int offset = 0,
    String? fechaDesde,
    String? fechaHasta,
  }) async {
    final queryParams = <String, dynamic>{
      'limit': limit,
      'offset': offset,
    };
    if (fechaDesde != null && fechaDesde.isNotEmpty) {
      queryParams['fecha_desde'] = fechaDesde;
    }
    if (fechaHasta != null && fechaHasta.isNotEmpty) {
      queryParams['fecha_hasta'] = fechaHasta;
    }

    final response = await _dio.get(
      ApiEndpoints.readings(idNodo),
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    return {'total': 0, 'lecturas': []};
  }

  // Estadísticas
  Future<Map<String, dynamic>> getStatistics(
    int idNodo, {
    String? fechaDesde,
    String? fechaHasta,
  }) async {
    final queryParams = <String, dynamic>{};
    if (fechaDesde != null && fechaDesde.isNotEmpty) {
      queryParams['fecha_desde'] = fechaDesde;
    }
    if (fechaHasta != null && fechaHasta.isNotEmpty) {
      queryParams['fecha_hasta'] = fechaHasta;
    }

    final response = await _dio.get(
      ApiEndpoints.statistics(idNodo),
      queryParameters: queryParams,
    );

    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al obtener estadísticas del nodo.');
  }

  // --- ADMINISTRACIÓN ---

  Future<Map<String, dynamic>> getAdminStats() async {
    final response = await _dio.get(ApiEndpoints.adminStats);
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al obtener estadísticas administrativas.');
  }

  Future<List<dynamic>> getAdminUsers() async {
    final response = await _dio.get(ApiEndpoints.adminUsers);
    if (response.statusCode == 200 && response.data is List) {
      return response.data as List<dynamic>;
    }
    return [];
  }

  Future<Map<String, dynamic>> getAdminUserReadings(
    int idUsuario, {
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.adminUserReadings(idUsuario),
      queryParameters: {'limit': limit, 'offset': offset},
    );
    if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al consultar mediciones del operador.');
  }

  Future<Map<String, dynamic>> createAdminUser({
    required String username,
    required String password,
    String? nombreCompleto,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.adminUsers,
      data: {
        'username': username,
        'password': password,
        if (nombreCompleto != null && nombreCompleto.isNotEmpty)
          'nombre_completo': nombreCompleto,
      },
    );
    if (response.statusCode == 201 && response.data is Map<String, dynamic>) {
      return response.data as Map<String, dynamic>;
    }
    throw Exception('Error al crear usuario en administración.');
  }

  Future<bool> toggleUserStatus(int idUsuario, bool activo) async {
    final response = await _dio.post(
      ApiEndpoints.adminToggleStatus(idUsuario),
      data: {'activo': activo},
    );
    return response.statusCode == 200;
  }

  Future<bool> revokeUserSession(int idUsuario) async {
    final response = await _dio.post(ApiEndpoints.adminRevokeSession(idUsuario));
    return response.statusCode == 200;
  }
}
