class Sede {
  final int id;
  final String nombre;
  final String? direccion;
  final String? telefono;
  final bool activo;

  const Sede({
    required this.id,
    required this.nombre,
    this.direccion,
    this.telefono,
    this.activo = true,
  });

  factory Sede.fromJson(Map<String, dynamic> json) {
    return Sede(
      id: (json['id'] as num).toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      direccion: json['direccion']?.toString(),
      telefono: json['telefono']?.toString(),
      activo: json['activo'] != false,
    );
  }
}

class Usuario {
  final int id;
  final String nombreCompleto;
  final String email;
  final String telefono;
  final String dni;
  final String rol;
  final int? sedeId;
  final String? sedeNombre;
  final String? avatarUrl;
  final String? fechaRegistroLima;
  final String? metodoRegistro;
  final bool registradoHoy;
  final bool esReciente;
  final int totalCitas;

  const Usuario({
    required this.id,
    required this.nombreCompleto,
    required this.email,
    required this.telefono,
    this.dni = '',
    required this.rol,
    this.sedeId,
    this.sedeNombre,
    this.avatarUrl,
    this.fechaRegistroLima,
    this.metodoRegistro,
    this.registradoHoy = false,
    this.esReciente = false,
    this.totalCitas = 0,
  });

  static String normalizeRole(String? rawRole) {
    final upper = (rawRole ?? 'CLIENTE').trim().toUpperCase();
    if (upper == 'ADMINISTRADOR' || upper == 'ADMINISTRADORA') return 'ADMIN';
    if (upper == 'CLIENTA') return 'CLIENTE';
    return upper;
  }

  bool get isAdmin => rol == 'ADMIN';
  bool get isAsistente => rol == 'ASISTENTE';
  bool get isEstilista => rol == 'ESTILISTA';
  bool get isCliente => rol == 'CLIENTE';
  bool get isStaffManager => rol == 'ADMIN' || rol == 'ASISTENTE';

  String get primerNombre {
    final parts = nombreCompleto.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : email;
  }

  factory Usuario.fromJson(Map<String, dynamic> json) {
    final rawName = (json['nombre_completo'] ?? json['nombre'] ?? '').toString().trim();
    return Usuario(
      id: (json['id'] as num).toInt(),
      nombreCompleto: rawName.isEmpty ? (json['email'] ?? 'Usuario').toString() : rawName,
      email: (json['email'] ?? '').toString(),
      telefono: (json['telefono'] ?? '').toString(),
      dni: (json['dni'] ?? '').toString(),
      rol: normalizeRole(json['rol']?.toString()),
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      sedeNombre: json['sede_nombre']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      fechaRegistroLima: json['fecha_registro_lima']?.toString(),
      metodoRegistro: json['metodo_registro']?.toString(),
      registradoHoy: json['registrado_hoy'] == true,
      esReciente: json['es_reciente'] == true,
      totalCitas: (json['total_citas'] as num?)?.toInt() ?? 0,
    );
  }
}
