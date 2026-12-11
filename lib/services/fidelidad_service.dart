import '../models/fidelidad_model.dart';
import 'api_client.dart';
import 'auth_service.dart';

class FidelidadService {
  FidelidadService._();

  static void _assertAdminLocal() {
    if (AuthService.currentUser?.isAdmin != true) {
      throw ApiException(
        403,
        'Acceso denegado: la marcación de fidelidad es exclusiva del rol ADMINISTRADOR.',
      );
    }
  }

  /// Solo lectura para clientas autenticadas (independiente por sede).
  static Future<FidelidadDetalle> getMiProgreso({int? sedeId}) async {
    final data = await ApiClient.get(
      '/fidelidad/mi-progreso',
      queryParams: {'sede_id': ?sedeId},
    );
    return FidelidadDetalle.fromJson(data);
  }

  /// Bandeja de notificaciones de fidelidad para la clienta autenticada.
  static Future<List<FidelidadNotificacion>> getMisNotificaciones() async {
    final data = await ApiClient.get('/fidelidad/mis-notificaciones');
    final list = (data['notificaciones'] as List<dynamic>? ?? []);
    return list
        .map((e) => FidelidadNotificacion.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> marcarNotificacionesLeidas() async {
    await ApiClient.patch('/fidelidad/notificaciones/leer-todas');
  }

  static Future<void> marcarNotificacionLeida(int id) async {
    await ApiClient.patch('/fidelidad/notificaciones/$id/leer');
  }

  /// Exclusivo ADMINISTRADOR.
  static Future<List<FidelidadClienteResumen>> getClientes({
    String? query,
    int? sedeId,
  }) async {
    _assertAdminLocal();
    final data = await ApiClient.get(
      '/fidelidad/clientes',
      queryParams: {
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        'sede_id': ?sedeId,
      },
    );
    final list = (data['clientes'] as List<dynamic>? ?? []);
    return list
        .map((e) => FidelidadClienteResumen.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Exclusivo ADMINISTRADOR.
  static Future<FidelidadDetalle> getClienteDetalle(
    int clienteId, {
    int? sedeId,
  }) async {
    _assertAdminLocal();
    final data = await ApiClient.get(
      '/fidelidad/clientes/$clienteId',
      queryParams: {'sede_id': ?sedeId},
    );
    return FidelidadDetalle.fromJson(data);
  }

  /// Exclusivo ADMINISTRADOR.
  static Future<FidelidadDetalle> marcarSello({
    required int clienteId,
    int? citaId,
    int? sedeId,
    int cantidad = 1,
    String? nota,
  }) async {
    _assertAdminLocal();
    final data = await ApiClient.post(
      '/fidelidad/marcar',
      body: {
        'cliente_id': clienteId,
        'cita_id': ?citaId,
        'sede_id': ?sedeId,
        'cantidad': cantidad,
        if (nota != null && nota.trim().isNotEmpty) 'nota': nota.trim(),
      },
    );
    return FidelidadDetalle.fromJson(data);
  }

  /// Exclusivo ADMINISTRADOR — Elimina una marcación puntual por ID de movimiento.
  static Future<FidelidadDetalle> eliminarMarcacionMovimiento(int movimientoId) async {
    _assertAdminLocal();
    final data = await ApiClient.delete('/fidelidad/movimientos/$movimientoId');
    return FidelidadDetalle.fromJson(data);
  }

  /// Exclusivo ADMINISTRADOR — Elimina la última marcación de la clienta en la sede.
  static Future<FidelidadDetalle> eliminarUltimaMarcacion({
    required int clienteId,
    int? sedeId,
  }) async {
    _assertAdminLocal();
    final data = await ApiClient.delete(
      '/fidelidad/clientes/$clienteId/ultima-marcacion',
      queryParams: {'sede_id': ?sedeId},
    );
    return FidelidadDetalle.fromJson(data);
  }

  /// Exclusivo ADMINISTRADOR.
  static Future<FidelidadDetalle> canjearRecompensa({
    required int clienteId,
    int? sedeId,
    int? cantidad,
    String? nota,
    String? mensajeNotificacion,
  }) async {
    _assertAdminLocal();
    final data = await ApiClient.post(
      '/fidelidad/canjear',
      body: {
        'cliente_id': clienteId,
        'sede_id': ?sedeId,
        'cantidad': ?cantidad,
        if (nota != null && nota.trim().isNotEmpty) 'nota': nota.trim(),
        if (mensajeNotificacion != null && mensajeNotificacion.trim().isNotEmpty)
          'mensaje_notificacion': mensajeNotificacion.trim(),
      },
    );
    return FidelidadDetalle.fromJson(data);
  }

  /// Exclusivo ADMINISTRADOR.
  static Future<FidelidadDetalle> actualizarMeta({
    required int clienteId,
    int? sedeId,
    required int metaSellos,
  }) async {
    _assertAdminLocal();
    final data = await ApiClient.patch(
      '/fidelidad/meta',
      body: {
        'cliente_id': clienteId,
        'sede_id': ?sedeId,
        'meta_sellos': metaSellos,
      },
    );
    return FidelidadDetalle.fromJson(data);
  }
}
