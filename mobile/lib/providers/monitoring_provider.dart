import 'package:flutter/foundation.dart';
import '../models/reading_model.dart';
import '../repositories/telemetry_repository.dart';

class MonitoringProvider extends ChangeNotifier {
  final TelemetryRepository _repository;

  ReadingModel? _latestReading;
  bool _isLoading = false;
  String? _errorMessage;

  MonitoringProvider(this._repository);

  ReadingModel? get latestReading => _latestReading;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchLatestReading(int idNodo) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _latestReading = await _repository.getLatestReading(idNodo);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
