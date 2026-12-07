class AppConfig {
  static const String appName = 'AgriSmart IoT';
  static const String appVersion = '1.0.0';

  // Configuración de red por defecto para despliegue en LAN
  static const String defaultHost = '172.16.40.250';
  static const int defaultPort = 8000;

  // Timeouts para red local Wi-Fi (evita bloqueos si la señal es débil)
  static const Duration connectTimeout = Duration(seconds: 4);
  static const Duration receiveTimeout = Duration(seconds: 6);

  // Intervalo de auto-refresco opcional
  static const Duration autoRefreshInterval = Duration(seconds: 15);
}
