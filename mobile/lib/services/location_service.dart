import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'api_service.dart';

class LocationService {
  final ApiService _apiService;
  Timer? _periodicTimer;
  StreamSubscription<Position>? _positionStreamSub;
  Position? _lastKnownPosition;
  String? _lastGpsError;

  LocationService(this._apiService);

  Position? get lastKnownPosition => _lastKnownPosition;
  String? get lastGpsError => _lastGpsError;
  bool get hasValidLocation => _lastKnownPosition != null;

  /// Solicita permisos y verifica el estado de localización en Android 13+
  Future<bool> checkAndRequestPermissions() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _lastGpsError = 'El GPS o servicio de ubicación está apagado en el dispositivo.';
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _lastGpsError = 'Permiso de ubicación denegado por el usuario.';
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _lastGpsError = 'Permiso denegado permanentemente. Habilítelo en Ajustes.';
        return false;
      }

      _lastGpsError = null;
      return true;
    } catch (e) {
      _lastGpsError = 'Error al comprobar permisos GPS: $e';
      return false;
    }
  }

  /// Obtiene la posición GPS actual con estrategia multinivel optimizada para Android 13
  Future<Position?> getCurrentPosition() async {
    final hasPerm = await checkAndRequestPermissions();
    if (!hasPerm) return _lastKnownPosition;

    // 1. Estrategia Rápida: Obtener la última posición conocida del sistema
    try {
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null) {
        _lastKnownPosition = lastPos;
      }
    } catch (_) {}

    // 2. Estrategia Satelital Hardware: AndroidSettings con forceLocationManager para redes offline
    try {
      LocationSettings locationSettings;
      if (defaultTargetPlatform == TargetPlatform.android) {
        locationSettings = AndroidSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 0,
          forceLocationManager: true, // Forzar uso directo de satélites GNSS/GPS sin depender de Google Play Services
          intervalDuration: const Duration(seconds: 15),
          timeLimit: const Duration(seconds: 20), // 20s para permitir enganche de satélites
        );
      } else {
        locationSettings = const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 20),
        );
      }

      final freshPos = await Geolocator.getCurrentPosition(
        locationSettings: locationSettings,
      );

      _lastKnownPosition = freshPos;
      _lastGpsError = null;
      return freshPos;
    } catch (e) {
      debugPrint('Aviso: Esperando enganche GPS o usando última conocida: $e');
      // Retornar la última conocida si existe
      return _lastKnownPosition;
    }
  }

  /// Inicia el rastreo y envío continuo/periódico de ubicación al servidor
  void startPeriodicTracking() async {
    stopPeriodicTracking();

    await checkAndRequestPermissions();

    // 1. Envío inicial inmediato
    _captureAndSend();

    // 2. Escuchar stream satelital nativo en Android 13
    try {
      LocationSettings streamSettings;
      if (defaultTargetPlatform == TargetPlatform.android) {
        streamSettings = AndroidSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 5, // Cada 5 metros de desplazamiento
          forceLocationManager: true,
          intervalDuration: const Duration(seconds: 30),
        );
      } else {
        streamSettings = const LocationSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 5,
        );
      }

      _positionStreamSub = Geolocator.getPositionStream(locationSettings: streamSettings).listen(
        (Position pos) {
          _lastKnownPosition = pos;
          _apiService.sendLocation(
            latitud: pos.latitude,
            longitud: pos.longitude,
            precision: pos.accuracy,
          );
        },
        onError: (err) {
          debugPrint('Error en stream satelital: $err');
        },
      );
    } catch (_) {}

    // 3. Temporizador de respaldo periódico cada 60 segundos
    _periodicTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _captureAndSend();
    });
  }

  /// Detiene el envío periódico (al cerrar sesión o bloquear la app)
  void stopPeriodicTracking() {
    _positionStreamSub?.cancel();
    _positionStreamSub = null;
    _periodicTimer?.cancel();
    _periodicTimer = null;
  }

  Future<void> _captureAndSend() async {
    final pos = await getCurrentPosition();
    if (pos != null) {
      await _apiService.sendLocation(
        latitud: pos.latitude,
        longitud: pos.longitude,
        precision: pos.accuracy,
      );
    }
  }
}
