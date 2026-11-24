import 'package:flutter/foundation.dart';
import '../models/reading_model.dart';
import '../repositories/telemetry_repository.dart';

class HistoryProvider extends ChangeNotifier {
  final TelemetryRepository _repository;

  List<ReadingModel> _readings = [];
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _fechaDesde;
  DateTime? _fechaHasta;

  HistoryProvider(this._repository);

  List<ReadingModel> get readings => _readings;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get fechaDesde => _fechaDesde;
  DateTime? get fechaHasta => _fechaHasta;

  void setDateFilters(DateTime? desde, DateTime? hasta) {
    _fechaDesde = desde;
    _fechaHasta = hasta;
    notifyListeners();
  }

  Future<void> fetchHistory(int idNodo, {int limit = 50}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final desdeStr = _fechaDesde?.toUtc().toIso8601String();
      final hastaStr = _fechaHasta?.toUtc().toIso8601String();

      _readings = await _repository.getHistoricalReadings(
        idNodo,
        limit: limit,
        fechaDesde: desdeStr,
        fechaHasta: hastaStr,
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
