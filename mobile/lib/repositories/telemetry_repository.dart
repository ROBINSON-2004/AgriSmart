import '../models/reading_model.dart';
import '../models/stats_model.dart';
import '../services/api_service.dart';

class TelemetryRepository {
  final ApiService _apiService;

  TelemetryRepository(this._apiService);

  Future<ReadingModel?> getLatestReading(int idNodo) async {
    final raw = await _apiService.getLatestReading(idNodo);
    if (raw == null) return null;
    return ReadingModel.fromJson(raw);
  }

  Future<List<ReadingModel>> getHistoricalReadings(
    int idNodo, {
    int limit = 50,
    int offset = 0,
    String? fechaDesde,
    String? fechaHasta,
  }) async {
    final raw = await _apiService.getHistoricalReadings(
      idNodo,
      limit: limit,
      offset: offset,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
    );
    final list = raw['lecturas'] as List<dynamic>? ?? [];
    return list
        .map((item) => ReadingModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<NodeStatisticsModel> getStatistics(
    int idNodo, {
    String? fechaDesde,
    String? fechaHasta,
  }) async {
    final raw = await _apiService.getStatistics(
      idNodo,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
    );
    return NodeStatisticsModel.fromJson(raw);
  }
}
