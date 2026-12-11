import '../models/cita_model.dart';
import '../models/usuario_model.dart';
import 'api_client.dart';

class DisponibilidadResult {
  final int duracionMin;
  final List<HorarioSlot> slots;
  final List<Usuario> estilistasSede;

  const DisponibilidadResult({
    required this.duracionMin,
    required this.slots,
    this.estilistasSede = const [],
  });
}

class CitasService {
  CitasService._();

  static Future<DisponibilidadResult> getDisponibilidad({
    required int sedeId,
    required String fecha,
    required int servicioId,
    int? estilistaId,
  }) async {
    final data = await ApiClient.get(
      '/citas/disponibilidad',
      queryParams: {
        'sede_id': sedeId,
        'fecha': fecha,
        'servicio_id': servicioId,
        'estilista_id': ?estilistaId,
      },
    );
    final list = (data['slots'] as List<dynamic>? ?? []);
    final rawEstilistas = (data['estilistas_sede'] as List<dynamic>? ?? []);
    return DisponibilidadResult(
      duracionMin: (data['duracion_calculada_min'] as num?)?.toInt() ?? 60,
      slots: list.map((e) => HorarioSlot.fromJson(e as Map<String, dynamic>)).toList(),
      estilistasSede: rawEstilistas
          .map((e) => Usuario.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<Cita> crearCita({
    required int sedeId,
    required int servicioId,
    required String fecha,
    required String horaInicio,
    int? estilistaId,
    int? promocionId,
    String? origen,
    String? estado,
    String? clienteNombre,
    String? clienteDni,
    String? clienteTelefono,
    int? clienteId,
    String? notas,
  }) async {
    final data = await ApiClient.post(
      '/citas',
      body: {
        'sede_id': sedeId,
        'servicio_id': servicioId,
        'fecha': fecha,
        'hora_inicio': horaInicio,
        'estilista_id': estilistaId,
        'promocion_id': ?promocionId,
        'origen': ?origen,
        'estado': ?estado,
        'cliente_nombre': ?clienteNombre,
        if (clienteDni != null && clienteDni.replaceAll(RegExp(r'\D'), '').isNotEmpty)
          'cliente_dni': clienteDni.replaceAll(RegExp(r'\D'), ''),
        'cliente_telefono': ?clienteTelefono,
        'cliente_id': ?clienteId,
        if (notas != null && notas.trim().isNotEmpty) 'notas': notas.trim(),
      },
    );
    return Cita.fromJson(data['cita'] as Map<String, dynamic>);
  }

  static Future<List<Cita>> getMisCitas() async {
    final data = await ApiClient.get('/citas/mis-citas');
    final list = (data['citas'] as List<dynamic>? ?? []);
    return list.map((e) => Cita.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Cita>> getCitasEstilista({String? fecha}) async {
    final data = await ApiClient.get(
      '/citas/estilista',
      queryParams: fecha != null ? {'fecha': fecha} : null,
    );
    final list = (data['citas'] as List<dynamic>? ?? []);
    return list.map((e) => Cita.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Cita>> getCitasGlobal({
    String? fecha,
    int? sedeId,
    int? estilistaId,
    bool sinAsignar = false,
    String? estado,
  }) async {
    final data = await ApiClient.get(
      '/citas',
      queryParams: {
        if (fecha != null && fecha.isNotEmpty) 'fecha': fecha,
        'sede_id': ?sedeId,
        if (sinAsignar) 'sin_asignar': 'true',
        if (!sinAsignar && estilistaId != null) 'estilista_id': estilistaId,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
      },
    );
    final list = (data['citas'] as List<dynamic>? ?? []);
    return list.map((e) => Cita.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Cita> actualizarEstado(int citaId, String estado) async {
    final data = await ApiClient.patch(
      '/citas/$citaId/estado',
      body: {'estado': estado},
    );
    return Cita.fromJson(data['cita'] as Map<String, dynamic>);
  }

  static Future<Cita> asignarEstilista(int citaId, int? estilistaId) async {
    final data = await ApiClient.patch(
      '/citas/$citaId/asignar',
      body: {'estilista_id': estilistaId},
    );
    return Cita.fromJson(data['cita'] as Map<String, dynamic>);
  }
}
