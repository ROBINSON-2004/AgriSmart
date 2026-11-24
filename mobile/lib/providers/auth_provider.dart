import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/storage_service.dart';

enum AuthStatus {
  initial,
  unauthenticated,
  needsPinSetup,
  locked,
  authenticated,
}

class AuthProvider extends ChangeNotifier {
  final StorageService _storageService;
  ApiService _apiService;
  late final LocationService _locationService;

  AuthStatus _status = AuthStatus.initial;
  UserModel? _currentUser;
  String? _authToken;
  String? _sessionInvalidationMessage;
  bool _isLoading = false;

  Timer? _inactivityTimer;
  DateTime _lastActivity = DateTime.now();
  static const Duration timeoutDuration = Duration(minutes: 2);

  AuthProvider(this._storageService, this._apiService) {
    _locationService = LocationService(_apiService);
    _apiService.onSessionInvalidated = _onSessionInvalidated;
    initAuth();
  }

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  String? get authToken => _authToken;
  String? get sessionInvalidationMessage => _sessionInvalidationMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  LocationService get locationService => _locationService;

  void updateApiService(ApiService newService) {
    _apiService = newService;
    _apiService.onSessionInvalidated = _onSessionInvalidated;
    if (_authToken != null) {
      _apiService.updateAuthToken(_authToken);
    }
  }

  void _onSessionInvalidated(String message) {
    _locationService.stopPeriodicTracking();
    _sessionInvalidationMessage = message;
    logout(remote: false);
  }

  void clearSessionMessage() {
    _sessionInvalidationMessage = null;
    notifyListeners();
  }

  // Inicialización al abrir la app
  Future<void> initAuth() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await _storageService.getAuthToken();
      final user = await _storageService.getUserData();
      final hasPin = await _storageService.hasAccessPin();

      if (token != null && user != null) {
        _authToken = token;
        _currentUser = user;
        _apiService.updateAuthToken(token);

        if (!hasPin) {
          _status = AuthStatus.needsPinSetup;
        } else {
          // Todo reingreso a la app mobile debe solicitar siempre el PIN de 6 dígitos
          _status = AuthStatus.locked;
        }
      } else {
        _status = AuthStatus.unauthenticated;
      }
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Registro de usuario
  Future<bool> register({
    required String username,
    required String password,
    String? nombreCompleto,
  }) async {
    _isLoading = true;
    _sessionInvalidationMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.register(
        username: username,
        password: password,
        nombreCompleto: nombreCompleto,
      );

      final token = res['access_token'] as String;
      final sessionId = res['session_id'] as String;
      final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);

      await _storageService.saveAuthSession(
        token: token,
        sessionId: sessionId,
        user: user,
      );

      _authToken = token;
      _currentUser = user;
      _apiService.updateAuthToken(token);
      _status = AuthStatus.needsPinSetup;
      return true;
    } catch (e) {
      _sessionInvalidationMessage = _apiService.handleError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Inicio de sesión con usuario y contraseña
  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _isLoading = true;
    _sessionInvalidationMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.login(
        username: username,
        password: password,
      );

      final token = res['access_token'] as String;
      final sessionId = res['session_id'] as String;
      final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);

      await _storageService.saveAuthSession(
        token: token,
        sessionId: sessionId,
        user: user,
      );

      _authToken = token;
      _currentUser = user;
      _apiService.updateAuthToken(token);

      final hasPin = await _storageService.hasAccessPin();
      if (!hasPin) {
        _status = AuthStatus.needsPinSetup;
      } else {
        _status = AuthStatus.authenticated;
        _locationService.startPeriodicTracking();
        _resetInactivityTimer();
      }
      return true;
    } catch (e) {
      _sessionInvalidationMessage = _apiService.handleError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Configuración del PIN de 6 dígitos
  Future<bool> setPin(String pin) async {
    if (pin.length != 6 || int.tryParse(pin) == null) {
      return false;
    }
    await _storageService.saveAccessPin(pin);
    _status = AuthStatus.authenticated;
    _locationService.startPeriodicTracking();
    _resetInactivityTimer();
    notifyListeners();
    return true;
  }

  // Desbloqueo mediante PIN de 6 dígitos
  Future<bool> verifyAndUnlockWithPin(String pin) async {
    final savedPin = await _storageService.getAccessPin();
    if (savedPin != null && savedPin == pin.trim()) {
      _status = AuthStatus.authenticated;
      _locationService.startPeriodicTracking();
      _resetInactivityTimer();
      notifyListeners();
      return true;
    }
    return false;
  }

  // Cierre de sesión
  Future<void> logout({bool remote = true}) async {
    _locationService.stopPeriodicTracking();
    _inactivityTimer?.cancel();
    if (remote) {
      await _apiService.logout();
    }
    await _storageService.clearAuthSession();
    _authToken = null;
    _currentUser = null;
    _apiService.updateAuthToken(null);
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  // --- CONTROL DE INACTIVIDAD DE 2 MINUTOS ---

  void recordUserActivity() {
    _lastActivity = DateTime.now();
    _storageService.updateLastActivity();
    if (_status == AuthStatus.authenticated) {
      _resetInactivityTimer();
    }
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = Timer(timeoutDuration, () {
      if (_status == AuthStatus.authenticated) {
        _locationService.stopPeriodicTracking();
        _status = AuthStatus.locked;
        notifyListeners();
      }
    });
  }

  void handleAppResumed() {
    if (_status == AuthStatus.authenticated) {
      final difference = DateTime.now().difference(_lastActivity);
      if (difference >= timeoutDuration) {
        _locationService.stopPeriodicTracking();
        _status = AuthStatus.locked;
        notifyListeners();
      } else {
        _resetInactivityTimer();
      }
    }
  }

  @override
  void dispose() {
    _locationService.stopPeriodicTracking();
    _inactivityTimer?.cancel();
    super.dispose();
  }
}
