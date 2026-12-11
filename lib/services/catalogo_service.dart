import '../models/servicio_model.dart';
import '../models/usuario_model.dart';
import 'api_client.dart';

class CatalogoService {
  CatalogoService._();

  static Future<List<Sede>> getSedes() async {
    final data = await ApiClient.get('/catalogo/sedes');
    final list = (data['sedes'] as List<dynamic>? ?? []);
    return list.map((e) => Sede.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Servicio>> getServicios({
    String? categoria,
    int? sedeId,
  }) async {
    final data = await ApiClient.get(
      '/catalogo/servicios',
      queryParams: {
        'categoria': ?categoria,
        'sede_id': ?sedeId,
      },
    );
    final list = (data['servicios'] as List<dynamic>? ?? []);
    return list.map((e) => Servicio.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Promocion>> getPromociones({int? sedeId}) async {
    final data = await ApiClient.get(
      '/catalogo/promociones',
      queryParams: sedeId != null ? {'sede_id': sedeId} : null,
    );
    final list = (data['promociones'] as List<dynamic>? ?? []);
    return list.map((e) => Promocion.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Usuario>> getEstilistas({int? sedeId}) async {
    final data = await ApiClient.get(
      '/catalogo/estilistas',
      queryParams: sedeId != null ? {'sede_id': sedeId} : null,
    );
    final list = (data['estilistas'] as List<dynamic>? ?? []);
    return list.map((e) => Usuario.fromJson(e as Map<String, dynamic>)).toList();
  }
}
