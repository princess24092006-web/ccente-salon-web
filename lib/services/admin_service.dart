import 'dart:convert';
import 'dart:typed_data';
import '../models/servicio_model.dart';
import '../models/usuario_model.dart';
import 'api_client.dart';

class AdminSedeResumen {
  final int sedeId;
  final String sedeNombre;
  final int totalActivas;
  final int sinAsignar;
  final double ingresosEstimados;

  const AdminSedeResumen({
    required this.sedeId,
    required this.sedeNombre,
    required this.totalActivas,
    required this.sinAsignar,
    required this.ingresosEstimados,
  });

  factory AdminSedeResumen.fromJson(Map<String, dynamic> json) {
    return AdminSedeResumen(
      sedeId: (json['sede_id'] as num?)?.toInt() ?? 0,
      sedeNombre: (json['sede_nombre'] ?? '').toString(),
      totalActivas: (json['total_activas'] as num?)?.toInt() ?? 0,
      sinAsignar: (json['sin_asignar'] as num?)?.toInt() ?? 0,
      ingresosEstimados: (json['ingresos_estimados'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class AdminResumen {
  final String? fecha;
  final int? sedeId;
  final int totalActivas;
  final int sinAsignar;
  final int pendientesWhatsapp;
  final int enProceso;
  final int completadas;
  final double ingresosEstimados;
  final int serviciosActivos;
  final int promocionesActivas;
  final int estilistasActivas;
  final List<AdminSedeResumen> porSede;

  const AdminResumen({
    this.fecha,
    this.sedeId,
    required this.totalActivas,
    required this.sinAsignar,
    required this.pendientesWhatsapp,
    required this.enProceso,
    required this.completadas,
    required this.ingresosEstimados,
    required this.serviciosActivos,
    required this.promocionesActivas,
    required this.estilistasActivas,
    this.porSede = const [],
  });

  factory AdminResumen.fromJson(Map<String, dynamic> json) {
    final rawSedes = (json['por_sede'] as List<dynamic>? ?? []);
    return AdminResumen(
      fecha: json['fecha']?.toString(),
      sedeId: json['sede_id'] != null ? (json['sede_id'] as num).toInt() : null,
      totalActivas: (json['total_activas'] as num?)?.toInt() ?? 0,
      sinAsignar: (json['sin_asignar'] as num?)?.toInt() ?? 0,
      pendientesWhatsapp: (json['pendientes_whatsapp'] as num?)?.toInt() ?? 0,
      enProceso: (json['en_proceso'] as num?)?.toInt() ?? 0,
      completadas: (json['completadas'] as num?)?.toInt() ?? 0,
      ingresosEstimados: (json['ingresos_estimados'] as num?)?.toDouble() ?? 0.0,
      serviciosActivos: (json['servicios_activos'] as num?)?.toInt() ?? 0,
      promocionesActivas: (json['promociones_activas'] as num?)?.toInt() ?? 0,
      estilistasActivas: (json['estilistas_activas'] as num?)?.toInt() ?? 0,
      porSede: rawSedes
          .map((e) => AdminSedeResumen.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class AdminService {
  AdminService._();

  static Future<AdminResumen> getResumen({String? fecha, int? sedeId}) async {
    final data = await ApiClient.get(
      '/admin/resumen',
      queryParams: {
        'fecha': ?fecha,
        'sede_id': ?sedeId,
      },
    );
    return AdminResumen.fromJson(data['resumen'] as Map<String, dynamic>);
  }

  static Future<List<Sede>> getSedesAdmin() async {
    final data = await ApiClient.get('/admin/sedes');
    final list = (data['sedes'] as List<dynamic>? ?? []);
    return list.map((e) => Sede.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Sede> actualizarSede({
    required int id,
    required String nombre,
    required String direccion,
    required String telefono,
    bool activo = true,
  }) async {
    final data = await ApiClient.put(
      '/admin/sedes/$id',
      body: {
        'nombre': nombre,
        'direccion': direccion,
        'telefono': telefono,
        'activo': activo,
      },
    );
    return Sede.fromJson(data['sede'] as Map<String, dynamic>);
  }

  static Future<List<Servicio>> getServiciosAdmin({int? sedeId}) async {
    final data = await ApiClient.get(
      '/admin/servicios',
      queryParams: sedeId != null ? {'sede_id': sedeId} : null,
    );
    final list = (data['servicios'] as List<dynamic>? ?? []);
    return list.map((e) => Servicio.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Servicio> guardarServicio({
    int? id,
    required String nombre,
    required String categoria,
    required String descripcion,
    required double precioBase,
    required int duracionBaseMin,
    String? tipoCabelloCompatible,
    String? nivelDanioMinimo,
    String? imagenUrl,
    Uint8List? imagenBytes,
    String? imagenFilename,
    bool quitarImagen = false,
    bool estado = true,
    List<ServicioSedeConfig>? sedesConfig,
  }) async {
    final fields = <String, String>{
      'nombre': nombre,
      'categoria': categoria,
      'descripcion': descripcion,
      'precio_base': precioBase.toStringAsFixed(2),
      'duracion_base_min': duracionBaseMin.toString(),
      'estado': estado ? 'true' : 'false',
      'quitar_imagen': quitarImagen ? 'true' : 'false',
      'tipo_cabello_compatible': ?tipoCabelloCompatible,
      'nivel_danio_minimo': ?nivelDanioMinimo,
      'imagen_url': ?imagenUrl,
      if (sedesConfig != null)
        'sedes_config': jsonEncode(sedesConfig.map((e) => e.toJson()).toList()),
    };
    final data = id == null
        ? await ApiClient.multipartPost(
            '/admin/servicios',
            fields: fields,
            fileBytes: imagenBytes,
            fileFieldName: 'imagen',
            filename: imagenFilename,
          )
        : await ApiClient.multipartPut(
            '/admin/servicios/$id',
            fields: fields,
            fileBytes: imagenBytes,
            fileFieldName: 'imagen',
            filename: imagenFilename,
          );
    return Servicio.fromJson(data['servicio'] as Map<String, dynamic>);
  }

  static Future<Servicio> actualizarServicioSede({
    required int servicioId,
    required int sedeId,
    required bool activo,
    double? precioOverride,
    int? duracionOverrideMin,
  }) async {
    final data = await ApiClient.put(
      '/admin/servicios/$servicioId/sedes/$sedeId',
      body: {
        'activo': activo,
        'precio_override': precioOverride,
        'duracion_override_min': duracionOverrideMin,
      },
    );
    return Servicio.fromJson(data['servicio'] as Map<String, dynamic>);
  }

  static Future<void> eliminarServicio(int id) async {
    await ApiClient.delete('/admin/servicios/$id');
  }

  static Future<List<Promocion>> getPromocionesAdmin({int? sedeId}) async {
    final data = await ApiClient.get(
      '/admin/promociones',
      queryParams: sedeId != null ? {'sede_id': sedeId} : null,
    );
    final list = (data['promociones'] as List<dynamic>? ?? []);
    return list.map((e) => Promocion.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Promocion> guardarPromocion({
    int? id,
    required String titulo,
    required String descripcion,
    required double precioOferta,
    int? sedeId,
    int? servicioId,
    required String fechaInicio,
    required String fechaFin,
    String? imagenUrl,
    Uint8List? imagenBytes,
    String? imagenFilename,
    bool quitarImagen = false,
    bool activo = true,
  }) async {
    final fields = <String, String>{
      'titulo': titulo,
      'descripcion': descripcion,
      'precio_oferta': precioOferta.toStringAsFixed(2),
      'sede_id': sedeId != null ? sedeId.toString() : '',
      'servicio_id': servicioId != null ? servicioId.toString() : '',
      'fecha_inicio': fechaInicio,
      'fecha_fin': fechaFin,
      'activo': activo ? 'true' : 'false',
      'estado': activo ? 'ACTIVA' : 'INACTIVA',
      'quitar_imagen': quitarImagen ? 'true' : 'false',
      'imagen_url': ?imagenUrl,
    };
    final data = id == null
        ? await ApiClient.multipartPost(
            '/admin/promociones',
            fields: fields,
            fileBytes: imagenBytes,
            fileFieldName: 'imagen',
            filename: imagenFilename,
          )
        : await ApiClient.multipartPut(
            '/admin/promociones/$id',
            fields: fields,
            fileBytes: imagenBytes,
            fileFieldName: 'imagen',
            filename: imagenFilename,
          );
    return Promocion.fromJson(data['promocion'] as Map<String, dynamic>);
  }

  static Future<void> eliminarPromocion(int id) async {
    await ApiClient.delete('/admin/promociones/$id');
  }

  static Future<List<Usuario>> getClientesAdmin({
    int? sedeId,
    String? filtro,
    String? query,
  }) async {
    final data = await ApiClient.get(
      '/admin/clientes',
      queryParams: {
        'sede_id': ?sedeId,
        if (filtro != null && filtro.isNotEmpty) 'filtro': filtro,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      },
    );
    final list = (data['clientes'] as List<dynamic>? ?? []);
    return list.map((e) => Usuario.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Usuario>> getUsuarios({String? rol, int? sedeId}) async {
    final data = await ApiClient.get(
      '/admin/usuarios',
      queryParams: {
        'rol': ?rol,
        'sede_id': ?sedeId,
      },
    );
    final list = (data['usuarios'] as List<dynamic>? ?? []);
    return list.map((e) => Usuario.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<Usuario> crearUsuario({
    required String nombreCompleto,
    required String dni,
    required String email,
    required String telefono,
    required String password,
    required String rol,
    int? sedeId,
    Uint8List? avatarBytes,
    String? avatarFilename,
  }) async {
    final fields = <String, String>{
      'nombre_completo': nombreCompleto,
      'dni': dni.replaceAll(RegExp(r'\D'), ''),
      'email': email,
      'telefono': telefono,
      'password': password,
      'rol': rol,
      'sede_id': sedeId != null ? sedeId.toString() : '',
    };
    final data = await ApiClient.multipartPost(
      '/admin/usuarios',
      fields: fields,
      fileBytes: avatarBytes,
      fileFieldName: 'avatar',
      filename: avatarFilename,
    );
    return Usuario.fromJson(data['usuario'] as Map<String, dynamic>);
  }

  static Future<Usuario> actualizarUsuario({
    required int id,
    required String nombreCompleto,
    String? dni,
    String? email,
    required String telefono,
    required String rol,
    int? sedeId,
    String? password,
    Uint8List? avatarBytes,
    String? avatarFilename,
    bool quitarAvatar = false,
  }) async {
    final fields = <String, String>{
      'nombre_completo': nombreCompleto,
      if (dni != null && dni.replaceAll(RegExp(r'\D'), '').isNotEmpty)
        'dni': dni.replaceAll(RegExp(r'\D'), ''),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      'telefono': telefono,
      'rol': rol,
      'sede_id': sedeId != null ? sedeId.toString() : '',
      'quitar_avatar': quitarAvatar ? 'true' : 'false',
      if (password != null && password.trim().length >= 6) 'password': password.trim(),
    };
    final data = await ApiClient.multipartPut(
      '/admin/usuarios/$id',
      fields: fields,
      fileBytes: avatarBytes,
      fileFieldName: 'avatar',
      filename: avatarFilename,
    );
    return Usuario.fromJson(data['usuario'] as Map<String, dynamic>);
  }

  static Future<String> cambiarPasswordUsuario({
    required int id,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final data = await ApiClient.patch(
      '/admin/usuarios/$id/password',
      body: {
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
    return (data['message'] ?? 'Contraseña actualizada correctamente.').toString();
  }
}
