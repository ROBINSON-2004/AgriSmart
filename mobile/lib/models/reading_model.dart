class ReadingModel {
  final int idLectura;
  final int idNodo;
  final double? tempAmbiente;
  final double? humedadAmbiente;
  final double? tempTermopar;
  final double? humedadSuelo;
  final double? phAgua;
  final double? rssi;
  final double? snr;
  final int? fCnt;
  final double? bateriaVoltaje;
  final DateTime registradoEn;
  final DateTime medidoEn;

  ReadingModel({
    required this.idLectura,
    required this.idNodo,
    this.tempAmbiente,
    this.humedadAmbiente,
    this.tempTermopar,
    this.humedadSuelo,
    this.phAgua,
    this.rssi,
    this.snr,
    this.fCnt,
    this.bateriaVoltaje,
    required this.registradoEn,
    required this.medidoEn,
  });

  factory ReadingModel.fromJson(Map<String, dynamic> json) {
    double? parseDouble(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString());
    }

    return ReadingModel(
      idLectura: json['id_lectura'] as int? ?? 0,
      idNodo: json['id_nodo'] as int? ?? 0,
      tempAmbiente: parseDouble(json['temp_ambiente']),
      humedadAmbiente: parseDouble(json['humedad_ambiente']),
      tempTermopar: parseDouble(json['temp_termopar']),
      humedadSuelo: parseDouble(json['humedad_suelo']),
      phAgua: parseDouble(json['ph_agua']),
      rssi: parseDouble(json['rssi']),
      snr: parseDouble(json['snr']),
      fCnt: json['f_cnt'] as int?,
      bateriaVoltaje: parseDouble(json['bateria_voltaje']),
      registradoEn: json['registrado_en'] != null
          ? DateTime.parse(json['registrado_en'] as String)
          : DateTime.now(),
      medidoEn: json['medido_en'] != null
          ? DateTime.parse(json['medido_en'] as String)
          : DateTime.now(),
    );
  }
}
