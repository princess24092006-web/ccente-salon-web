import 'package:flutter/foundation.dart';

/// Configuración centralizada de conexión con el backend Node.js/Express.
/// - Web / Desktop / iOS Simulator: http://localhost:3000/api
/// - Emulador Android: http://10.0.2.2:3000/api
/// - Dispositivo físico o entorno custom: usar --dart-define=API_BASE_URL=...
///   o actualizar [customBaseUrl] en tiempo de ejecución.
class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String localhostUrl = 'http://localhost:3000/api';
  static const String androidEmulatorUrl = 'http://10.0.2.2:3000/api';
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue: '398878764390-7m7ip792finecifqq25nep2gg7gkp61c.apps.googleusercontent.com',
  );

  static String? customBaseUrl;

  static String get baseUrl {
    if (customBaseUrl != null && customBaseUrl!.trim().isNotEmpty) {
      return customBaseUrl!.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (_envBaseUrl.trim().isNotEmpty) {
      return _envBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return androidEmulatorUrl;
    }
    return localhostUrl;
  }

  static Uri uri(String path, [Map<String, dynamic>? queryParams]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final raw = Uri.parse('$baseUrl$normalizedPath');
    if (queryParams == null || queryParams.isEmpty) {
      return raw;
    }
    final filtered = <String, String>{};
    queryParams.forEach((key, value) {
      if (value != null && value.toString().trim().isNotEmpty) {
        filtered[key] = value.toString();
      }
    });
    return raw.replace(queryParameters: filtered.isEmpty ? null : filtered);
  }

  /// Resuelve rutas relativas de archivos estáticos (ej. /uploads/avatars/...)
  /// usando el host activo de [baseUrl], o mantiene URLs absolutas (https://...).
  static String? resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final apiUri = Uri.parse(baseUrl);
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return apiUri
        .replace(path: normalized, query: null, fragment: null)
        .toString();
  }
}
