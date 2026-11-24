class UserModel {
  final int idUsuario;
  final String username;
  final String? nombreCompleto;
  final bool activo;
  final DateTime creadoEn;

  UserModel({
    required this.idUsuario,
    required this.username,
    this.nombreCompleto,
    required this.activo,
    required this.creadoEn,
  });

  bool get isAdmin => username.toLowerCase() == 'admin' || username.toLowerCase().startsWith('admin');

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      idUsuario: json['id_usuario'] as int,
      username: json['username'] as String,
      nombreCompleto: json['nombre_completo'] as String?,
      activo: json['activo'] as bool? ?? true,
      creadoEn: DateTime.tryParse(json['creado_en'] ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id_usuario': idUsuario,
      'username': username,
      'nombre_completo': nombreCompleto,
      'activo': activo,
      'creado_en': creadoEn.toIso8601String(),
    };
  }
}
