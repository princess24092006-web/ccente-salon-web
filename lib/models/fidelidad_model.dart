class FidelidadCuenta {
  final int clienteId;
  final int? sedeId;
  final String? sedeNombre;
  final int sellosActuales;
  final int sellosTotales;
  final int canjesTotales;
  final int metaSellos;
  final String? ultimaMarcacionAt;
  final String? actualizadoPorAdmin;

  const FidelidadCuenta({
    required this.clienteId,
    this.sedeId,
    this.sedeNombre,
    required this.sellosActuales,
    required this.sellosTotales,
    required this.canjesTotales,
    required this.metaSellos,
    this.ultimaMarcacionAt,
    this.actualizadoPorAdmin,
  });

  bool get listoParaCanje => sellosActuales >= metaSellos;

  factory FidelidadCuenta.fromJson(Map<String, dynamic> json) {
    return FidelidadCuenta(
      clienteId: (json['cliente_id'] as num?)?.toInt() ?? 0,
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      sedeNombre: json['sede_nombre']?.toString(),
      sellosActuales: (json['sellos_actuales'] as num?)?.toInt() ?? 0,
      sellosTotales: (json['sellos_totales'] as num?)?.toInt() ?? 0,
      canjesTotales: (json['canjes_totales'] as num?)?.toInt() ?? 0,
      metaSellos: (json['meta_sellos'] as num?)?.toInt() ?? 5,
      ultimaMarcacionAt: json['ultima_marcacion_at']?.toString(),
      actualizadoPorAdmin: json['actualizado_por_admin']?.toString(),
    );
  }
}

class FidelidadSedeResumen {
  final int sedeId;
  final String sedeNombre;
  final int sellosActuales;
  final int sellosTotales;
  final int canjesTotales;
  final int metaSellos;

  const FidelidadSedeResumen({
    required this.sedeId,
    required this.sedeNombre,
    required this.sellosActuales,
    required this.sellosTotales,
    required this.canjesTotales,
    required this.metaSellos,
  });

  factory FidelidadSedeResumen.fromJson(Map<String, dynamic> json) {
    return FidelidadSedeResumen(
      sedeId: (json['sede_id'] as num?)?.toInt() ?? 0,
      sedeNombre: (json['sede_nombre'] ?? '').toString(),
      sellosActuales: (json['sellos_actuales'] as num?)?.toInt() ?? 0,
      sellosTotales: (json['sellos_totales'] as num?)?.toInt() ?? 0,
      canjesTotales: (json['canjes_totales'] as num?)?.toInt() ?? 0,
      metaSellos: (json['meta_sellos'] as num?)?.toInt() ?? 5,
    );
  }
}

class FidelidadMovimiento {
  final int id;
  final int clienteId;
  final int? citaId;
  final int? sedeId;
  final String? sedeNombre;
  final int adminId;
  final String? adminNombre;
  final String tipo;
  final int cantidad;
  final String? nota;
  final String? createdAt;

  const FidelidadMovimiento({
    required this.id,
    required this.clienteId,
    this.citaId,
    this.sedeId,
    this.sedeNombre,
    required this.adminId,
    this.adminNombre,
    required this.tipo,
    required this.cantidad,
    this.nota,
    this.createdAt,
  });

  factory FidelidadMovimiento.fromJson(Map<String, dynamic> json) {
    return FidelidadMovimiento(
      id: (json['id'] as num).toInt(),
      clienteId: (json['cliente_id'] as num).toInt(),
      citaId: json['cita_id'] != null ? (json['cita_id'] as num).toInt() : null,
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      sedeNombre: json['sede_nombre']?.toString(),
      adminId: (json['admin_id'] as num?)?.toInt() ?? 0,
      adminNombre: json['admin_nombre']?.toString(),
      tipo: (json['tipo'] ?? 'MARCACION').toString().toUpperCase(),
      cantidad: (json['cantidad'] as num?)?.toInt() ?? 0,
      nota: json['nota']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class FidelidadCitaResumen {
  final int id;
  final String fechaCita;
  final String horaInicio;
  final String servicioNombre;
  final String sedeNombre;
  final int? sedeId;
  final bool yaMarcada;
  final int? marcacionId;

  const FidelidadCitaResumen({
    required this.id,
    required this.fechaCita,
    required this.horaInicio,
    required this.servicioNombre,
    required this.sedeNombre,
    this.sedeId,
    required this.yaMarcada,
    this.marcacionId,
  });

  factory FidelidadCitaResumen.fromJson(Map<String, dynamic> json) {
    return FidelidadCitaResumen(
      id: (json['id'] as num).toInt(),
      fechaCita: (json['fecha_cita'] ?? '').toString(),
      horaInicio: (json['hora_inicio'] ?? '').toString(),
      servicioNombre: (json['servicio_nombre'] ?? 'Servicio').toString(),
      sedeNombre: (json['sede_nombre'] ?? '').toString(),
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      yaMarcada: json['ya_marcada'] == true,
      marcacionId: json['marcacion_id'] != null ? (json['marcacion_id'] as num).toInt() : null,
    );
  }
}

class FidelidadClienteResumen {
  final int clienteId;
  final String nombreCompleto;
  final String email;
  final String telefono;
  final int? sedeId;
  final String? sedeNombre;
  final int? sedeFidelidadId;
  final String? sedeFidelidadNombre;
  final int sellosActuales;
  final int sellosTotales;
  final int canjesTotales;
  final int metaSellos;
  final String? ultimaMarcacionAt;
  final int citasCompletadas;

  const FidelidadClienteResumen({
    required this.clienteId,
    required this.nombreCompleto,
    required this.email,
    required this.telefono,
    this.sedeId,
    this.sedeNombre,
    this.sedeFidelidadId,
    this.sedeFidelidadNombre,
    required this.sellosActuales,
    required this.sellosTotales,
    required this.canjesTotales,
    required this.metaSellos,
    this.ultimaMarcacionAt,
    required this.citasCompletadas,
  });

  bool get listoParaCanje => sellosActuales >= metaSellos;

  factory FidelidadClienteResumen.fromJson(Map<String, dynamic> json) {
    return FidelidadClienteResumen(
      clienteId: (json['cliente_id'] as num).toInt(),
      nombreCompleto: (json['nombre_completo'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      telefono: (json['telefono'] ?? '').toString(),
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      sedeNombre: json['sede_nombre']?.toString(),
      sedeFidelidadId: json['sede_fidelidad_id'] != null
          ? (json['sede_fidelidad_id'] as num).toInt()
          : null,
      sedeFidelidadNombre: json['sede_fidelidad_nombre']?.toString(),
      sellosActuales: (json['sellos_actuales'] as num?)?.toInt() ?? 0,
      sellosTotales: (json['sellos_totales'] as num?)?.toInt() ?? 0,
      canjesTotales: (json['canjes_totales'] as num?)?.toInt() ?? 0,
      metaSellos: (json['meta_sellos'] as num?)?.toInt() ?? 5,
      ultimaMarcacionAt: json['ultima_marcacion_at']?.toString(),
      citasCompletadas: (json['citas_completadas'] as num?)?.toInt() ?? 0,
    );
  }
}

class FidelidadNotificacion {
  final int id;
  final int clienteId;
  final int? sedeId;
  final String? sedeNombre;
  final String tipo;
  final String titulo;
  final String mensaje;
  final bool leida;
  final String? createdAt;

  const FidelidadNotificacion({
    required this.id,
    required this.clienteId,
    this.sedeId,
    this.sedeNombre,
    required this.tipo,
    required this.titulo,
    required this.mensaje,
    required this.leida,
    this.createdAt,
  });

  factory FidelidadNotificacion.fromJson(Map<String, dynamic> json) {
    return FidelidadNotificacion(
      id: (json['id'] as num?)?.toInt() ?? 0,
      clienteId: (json['cliente_id'] as num?)?.toInt() ?? 0,
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      sedeNombre: json['sede_nombre']?.toString(),
      tipo: (json['tipo'] ?? 'FIDELIDAD_CANJE').toString().toUpperCase(),
      titulo: (json['titulo'] ?? 'Tarjeta de Fidelidad Canjeada').toString(),
      mensaje: (json['mensaje'] ?? 'TU TARJETA YA FUE CANJEADA').toString(),
      leida: json['leida'] == true,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class FidelidadDetalle {
  final String clienteNombre;
  final String clienteEmail;
  final String clienteTelefono;
  final int? sedeId;
  final String? sedeNombre;
  final int? sedeActualId;
  final String? sedeActualNombre;
  final FidelidadCuenta cuenta;
  final List<FidelidadSedeResumen> cuentasPorSede;
  final List<FidelidadMovimiento> movimientos;
  final List<FidelidadCitaResumen> citasCompletadas;
  final List<FidelidadNotificacion> notificaciones;
  final int noLeidas;

  const FidelidadDetalle({
    required this.clienteNombre,
    required this.clienteEmail,
    required this.clienteTelefono,
    this.sedeId,
    this.sedeNombre,
    this.sedeActualId,
    this.sedeActualNombre,
    required this.cuenta,
    this.cuentasPorSede = const [],
    required this.movimientos,
    required this.citasCompletadas,
    this.notificaciones = const [],
    this.noLeidas = 0,
  });

  factory FidelidadDetalle.fromJson(Map<String, dynamic> json) {
    final cli = (json['cliente'] as Map<String, dynamic>? ?? {});
    final sedeActual = (json['sede_actual'] as Map<String, dynamic>? ?? {});
    final cuentaMap = (json['cuenta'] as Map<String, dynamic>? ?? {});
    final cuentasSedeList = (json['cuentas_por_sede'] as List<dynamic>? ?? []);
    final movList = (json['movimientos'] as List<dynamic>? ?? []);
    final citasList = (json['citas_completadas'] as List<dynamic>? ?? []);
    final notifList = (json['notificaciones'] as List<dynamic>? ?? []);
    return FidelidadDetalle(
      clienteNombre: (cli['nombre_completo'] ?? 'Clienta').toString(),
      clienteEmail: (cli['email'] ?? '').toString(),
      clienteTelefono: (cli['telefono'] ?? '').toString(),
      sedeId: cli['sede_id'] != null ? (cli['sede_id'] as num).toInt() : null,
      sedeNombre: cli['sede_nombre']?.toString(),
      sedeActualId: sedeActual['id'] != null ? (sedeActual['id'] as num).toInt() : null,
      sedeActualNombre: sedeActual['nombre']?.toString(),
      cuenta: FidelidadCuenta.fromJson(cuentaMap),
      cuentasPorSede: cuentasSedeList
          .map((e) => FidelidadSedeResumen.fromJson(e as Map<String, dynamic>))
          .toList(),
      movimientos: movList
          .map((e) => FidelidadMovimiento.fromJson(e as Map<String, dynamic>))
          .toList(),
      citasCompletadas: citasList
          .map((e) => FidelidadCitaResumen.fromJson(e as Map<String, dynamic>))
          .toList(),
      notificaciones: notifList
          .map((e) => FidelidadNotificacion.fromJson(e as Map<String, dynamic>))
          .toList(),
      noLeidas: (json['no_leidas'] as num?)?.toInt() ?? 0,
    );
  }
}
