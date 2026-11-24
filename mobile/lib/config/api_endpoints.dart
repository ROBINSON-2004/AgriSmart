class ApiEndpoints {
  static const String health = '/health';
  static const String nodes = '/api/v1/nodos';
  static const String readingsBase = '/api/v1/lecturas';
  static const String locations = '/api/v1/ubicaciones';
  
  // Endpoints de Autenticación
  static const String authRegister = '/api/v1/auth/register';
  static const String authLogin = '/api/v1/auth/login';
  static const String authLogout = '/api/v1/auth/logout';
  static const String authMe = '/api/v1/auth/me';

  // Endpoints de Administración
  static const String adminStats = '/api/v1/admin/stats';
  static const String adminUsers = '/api/v1/admin/users';
  static String adminUserReadings(int idUsuario) => '/api/v1/admin/users/$idUsuario/lecturas';
  static String adminToggleStatus(int idUsuario) => '/api/v1/admin/users/$idUsuario/toggle-status';
  static String adminRevokeSession(int idUsuario) => '/api/v1/admin/users/$idUsuario/revoke-session';

  static String nodeDetail(int idNodo) => '/api/v1/nodos/$idNodo';
  static String readings(int idNodo) => '/api/v1/lecturas/$idNodo';
  static String latestReading(int idNodo) => '/api/v1/lecturas/$idNodo/ultima';
  static String statistics(int idNodo) => '/api/v1/estadisticas/$idNodo';
}
