class MetricStats {
  final double? min;
  final double? max;
  final double? avg;
  final int conteo;

  MetricStats({
    this.min,
    this.max,
    this.avg,
    this.conteo = 0,
  });

  factory MetricStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return MetricStats();
    double? parseDouble(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString());
    }

    return MetricStats(
      min: parseDouble(json['min']),
      max: parseDouble(json['max']),
      avg: parseDouble(json['avg']),
      conteo: json['conteo'] as int? ?? 0,
    );
  }
}

class NodeStatisticsModel {
  final int idNodo;
  final String devEui;
  final String nombre;
  final String parcela;
  final int totalLecturas;
  final Map<String, MetricStats> metricas;

  NodeStatisticsModel({
    required this.idNodo,
    required this.devEui,
    required this.nombre,
    required this.parcela,
    required this.totalLecturas,
    required this.metricas,
  });

  factory NodeStatisticsModel.fromJson(Map<String, dynamic> json) {
    final rawMetrics = json['metricas'] as Map<String, dynamic>? ?? {};
    final parsedMetrics = <String, MetricStats>{};

    rawMetrics.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedMetrics[key] = MetricStats.fromJson(value);
      }
    });

    return NodeStatisticsModel(
      idNodo: json['id_nodo'] as int? ?? 0,
      devEui: json['dev_eui'] as String? ?? '',
      nombre: json['nombre'] as String? ?? '',
      parcela: json['parcela'] as String? ?? '',
      totalLecturas: json['total_lecturas'] as int? ?? 0,
      metricas: parsedMetrics,
    );
  }
}
