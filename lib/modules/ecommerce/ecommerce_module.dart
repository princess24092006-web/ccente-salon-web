import '../../services/api_client.dart';

/// Modelo base del futuro módulo E-commerce capilar de CCente Salon Spa.
/// Mantiene aislamiento modular respecto a citas y fidelidad.
class Producto {
  final int id;
  final String nombre;
  final String categoria;
  final String descripcion;
  final double precio;
  final int stock;
  final String? imagenUrl;

  const Producto({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.descripcion,
    required this.precio,
    required this.stock,
    this.imagenUrl,
  });

  bool get disponible => stock > 0;

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: (json['id'] as num).toInt(),
      nombre: (json['nombre'] ?? '').toString(),
      categoria: (json['categoria'] ?? 'Capilar').toString(),
      descripcion: (json['descripcion'] ?? '').toString(),
      precio: (json['precio'] as num?)?.toDouble() ?? 0.0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      imagenUrl: json['imagen_url']?.toString(),
    );
  }
}

class EcommerceService {
  EcommerceService._();

  static Future<List<Producto>> getProductos({
    String? categoria,
    bool soloEnStock = false,
  }) async {
    final data = await ApiClient.get(
      '/ecommerce/productos',
      queryParams: {
        'categoria': ?categoria,
        if (soloEnStock) 'en_stock': 'true',
      },
    );
    final list = (data['productos'] as List<dynamic>? ?? []);
    return list.map((e) => Producto.fromJson(e as Map<String, dynamic>)).toList();
  }
}
