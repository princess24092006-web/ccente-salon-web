class ServicioSedeConfig {
  final int sedeId;
  final String sedeNombre;
  final bool activo;
  final double? precioOverride;
  final int? duracionOverrideMin;

  const ServicioSedeConfig({
    required this.sedeId,
    required this.sedeNombre,
    this.activo = true,
    this.precioOverride,
    this.duracionOverrideMin,
  });

  factory ServicioSedeConfig.fromJson(Map<String, dynamic> json) {
    return ServicioSedeConfig(
      sedeId: (json['sede_id'] as num).toInt(),
      sedeNombre: (json['sede_nombre'] ?? '').toString(),
      activo: json['activo'] != false,
      precioOverride: (json['precio_override'] as num?)?.toDouble(),
      duracionOverrideMin: (json['duracion_override_min'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sede_id': sedeId,
      'activo': activo,
      'precio_override': precioOverride,
      'duracion_override_min': duracionOverrideMin,
    };
  }
}

class Servicio {
  final int id;
  final String nombre;
  final String categoria;
  final String descripcion;
  final double precioBase;
  final int duracionBaseMin;
  final String? tipoCabelloCompatible;
  final String? nivelDanioMinimo;
  final String? imagenUrl;
  final bool estado;
  final List<ServicioSedeConfig> sedesConfig;

  const Servicio({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.descripcion,
    required this.precioBase,
    required this.duracionBaseMin,
    this.tipoCabelloCompatible,
    this.nivelDanioMinimo,
    this.imagenUrl,
    this.estado = true,
    this.sedesConfig = const [],
  });

  double get precio => precioBase;
  bool get activo => estado;

  bool activoEnSede(int sedeId) {
    for (final cfg in sedesConfig) {
      if (cfg.sedeId == sedeId) return estado && cfg.activo;
    }
    return estado;
  }

  factory Servicio.fromJson(Map<String, dynamic> json) {
    final rawConfigs = (json['sedes_config'] as List<dynamic>? ?? []);
    return Servicio(
      id: (json['id'] as num).toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      categoria: (json['categoria'] ?? 'Cabello').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      precioBase: (json['precio_base'] as num?)?.toDouble() ??
          (json['precio'] as num?)?.toDouble() ??
          0.0,
      duracionBaseMin: (json['duracion_base_min'] as num?)?.toInt() ?? 60,
      tipoCabelloCompatible: json['tipo_cabello_compatible']?.toString(),
      nivelDanioMinimo: json['nivel_danio_minimo']?.toString(),
      imagenUrl: json['imagen_url']?.toString(),
      estado: json['estado'] != false && json['activo'] != false,
      sedesConfig: rawConfigs
          .map((e) => ServicioSedeConfig.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Promocion {
  final int id;
  final String titulo;
  final String descripcion;
  final double precioOferta;
  final int? sedeId;
  final String sedeNombre;
  final int? servicioId;
  final String? servicioNombre;
  final String? fechaInicio;
  final String? fechaFin;
  final String? imagenUrl;
  final String estado;

  const Promocion({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.precioOferta,
    this.sedeId,
    required this.sedeNombre,
    this.servicioId,
    this.servicioNombre,
    this.fechaInicio,
    this.fechaFin,
    this.imagenUrl,
    this.estado = 'ACTIVA',
  });

  bool get activo => estado.toUpperCase() == 'ACTIVA';

  factory Promocion.fromJson(Map<String, dynamic> json) {
    return Promocion(
      id: (json['id'] as num).toInt(),
      titulo: (json['titulo'] ?? '').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      precioOferta: (json['precio_oferta'] as num?)?.toDouble() ??
          (json['precio_promocional'] as num?)?.toDouble() ??
          0.0,
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      sedeNombre: (json['sede_nombre'] ?? 'Todas las sedes').toString(),
      servicioId: json['servicio_id'] != null ? (json['servicio_id'] as num).toInt() : null,
      servicioNombre: json['servicio_nombre']?.toString(),
      fechaInicio: json['fecha_inicio']?.toString(),
      fechaFin: json['fecha_fin']?.toString(),
      imagenUrl: json['imagen_url']?.toString(),
      estado: (json['estado'] ?? (json['activo'] == false ? 'INACTIVA' : 'ACTIVA'))
          .toString()
          .toUpperCase(),
    );
  }
}
