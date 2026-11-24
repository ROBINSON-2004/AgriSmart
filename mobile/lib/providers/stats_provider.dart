import 'package:flutter/foundation.dart';
import '../models/stats_model.dart';
import '../repositories/telemetry_repository.dart';

class StatsProvider extends ChangeNotifier {
  final TelemetryRepository _repository;

  NodeStatisticsModel? _stats;
  bool _isLoading = false;
  String? _errorMessage;
  DateTime? _fechaDesde;
  DateTime? _fechaHasta;

  StatsProvider(this._repository);

  NodeStatisticsModel? get stats => _stats;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime? get fechaDesde => _fechaDesde;
  DateTime? get fechaHasta => _fechaHasta;

  void setDateFilters(DateTime? desde, DateTime? hasta) {
    _fechaDesde = desde;
    _fechaHasta = hasta;
    notifyListeners();
  }

  Future<void> fetchStats(int idNodo) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final desdeStr = _fechaDesde?.toUtc().toIso8601String();
      final hastaStr = _fechaHasta?.toUtc().toIso8601String();

      _stats = await _repository.getStatistics(
        idNodo,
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
