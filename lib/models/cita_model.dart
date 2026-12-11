class HorarioSlot {
  final String horaInicio;
  final String horaFin;
  final bool disponible;
  final String? motivo;
  final List<int> estilistasDisponiblesIds;

  const HorarioSlot({
    required this.horaInicio,
    required this.horaFin,
    required this.disponible,
    this.motivo,
    this.estilistasDisponiblesIds = const [],
  });

  bool get esManana {
    final h = int.tryParse(horaInicio.split(':').first) ?? 9;
    return h < 13;
  }

  factory HorarioSlot.fromJson(Map<String, dynamic> json) {
    final rawIds = (json['estilistas_disponibles_ids'] as List<dynamic>? ?? []);
    return HorarioSlot(
      horaInicio: (json['hora_inicio'] ?? '').toString(),
      horaFin: (json['hora_fin'] ?? '').toString(),
      disponible: json['disponible'] == true,
      motivo: json['motivo']?.toString(),
      estilistasDisponiblesIds: rawIds
          .map((e) => (e as num?)?.toInt())
          .whereType<int>()
          .toList(),
    );
  }
}

class Cita {
  final int id;
  final int? clienteId;
  final int? estilistaId;
  final int? servicioId;
  final int? sedeId;
  final String fechaCita;
  final String horaInicio;
  final String horaFin;
  final int duracionCalculadaMin;
  final double montoTotal;
  final String estado;
  final String origen;
  final String? notasDiagnostico;
  final String sedeNombre;
  final String servicioNombre;
  final String? servicioCategoria;
  final String clienteNombre;
  final String clienteTelefono;
  final String? estilistaNombre;

  const Cita({
    required this.id,
    this.clienteId,
    this.estilistaId,
    this.servicioId,
    this.sedeId,
    required this.fechaCita,
    required this.horaInicio,
    required this.horaFin,
    required this.duracionCalculadaMin,
    required this.montoTotal,
    required this.estado,
    required this.origen,
    this.notasDiagnostico,
    required this.sedeNombre,
    required this.servicioNombre,
    this.servicioCategoria,
    required this.clienteNombre,
    required this.clienteTelefono,
    this.estilistaNombre,
  });

  String get fecha => fechaCita;
  double get precioTotal => montoTotal;
  String? get notas => notasDiagnostico;
  bool get sinEstilista => estilistaId == null;

  factory Cita.fromJson(Map<String, dynamic> json) {
    return Cita(
      id: (json['id'] as num).toInt(),
      clienteId: json['cliente_id'] != null ? (json['cliente_id'] as num).toInt() : null,
      estilistaId: json['estilista_id'] != null ? (json['estilista_id'] as num).toInt() : null,
      servicioId: json['servicio_id'] != null ? (json['servicio_id'] as num).toInt() : null,
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      fechaCita: (json['fecha_cita'] ?? json['fecha'] ?? '').toString(),
      horaInicio: (json['hora_inicio'] ?? '').toString(),
      horaFin: (json['hora_fin'] ?? '').toString(),
      duracionCalculadaMin: (json['duracion_calculada_min'] as num?)?.toInt() ?? 60,
      montoTotal: (json['monto_total'] as num?)?.toDouble() ??
          (json['precio_total'] as num?)?.toDouble() ??
          0.0,
      estado: (json['estado'] ?? 'PENDIENTE_WHATSAPP').toString().toUpperCase(),
      origen: (json['origen'] ?? 'APP').toString().toUpperCase(),
      notasDiagnostico: (json['notas_diagnostico'] ?? json['notas'])?.toString(),
      sedeNombre: (json['sede_nombre'] ?? 'Sede').toString(),
      servicioNombre: (json['servicio_nombre'] ?? 'Servicio').toString(),
      servicioCategoria: json['servicio_categoria']?.toString(),
      clienteNombre: (json['cliente_nombre'] ?? 'Cliente').toString(),
      clienteTelefono: (json['cliente_telefono'] ?? '').toString(),
      estilistaNombre: json['estilista_nombre']?.toString(),
    );
  }
}
