class NodeModel {
  final int idNodo;
  final String devEui;
  final String nombre;
  final String parcela;
  final bool activo;
  final DateTime creadoEn;

  NodeModel({
    required this.idNodo,
    required this.devEui,
    required this.nombre,
    required this.parcela,
    required this.activo,
    required this.creadoEn,
  });

  factory NodeModel.fromJson(Map<String, dynamic> json) {
    return NodeModel(
      idNodo: json['id_nodo'] as int,
      devEui: json['dev_eui'] as String? ?? '',
      nombre: json['nombre'] as String? ?? 'Sin nombre',
      parcela: json['parcela'] as String? ?? 'Sin parcela',
      activo: json['activo'] as bool? ?? true,
      creadoEn: json['creado_en'] != null 
          ? DateTime.parse(json['creado_en'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_nodo': idNodo,
      'dev_eui': devEui,
      'nombre': nombre,
      'parcela': parcela,
      'activo': activo,
      'creado_en': creadoEn.toIso8601String(),
    };
  }
}
