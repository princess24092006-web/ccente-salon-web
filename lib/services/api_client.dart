import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final Map<String, dynamic>? body;

  ApiException(this.statusCode, this.message, [this.body]);

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static const Duration _requestTimeout = Duration(seconds: 25);
  static String? token;

  static Map<String, String> _headers() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-Client-Platform': kIsWeb ? 'web' : 'mobile',
    };
    if (token != null && token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final response = await http
          .get(ApiConfig.uri(path, queryParams), headers: _headers())
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'No se pudo conectar con el servidor (${ApiConfig.baseUrl}). Verifica que el backend esté encendido.');
    }
  }

  static Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await http
          .post(
            ApiConfig.uri(path),
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Error de conexión con el servidor.');
    }
  }

  static Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await http
          .put(
            ApiConfig.uri(path),
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Error de conexión con el servidor.');
    }
  }

  static Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await http
          .patch(
            ApiConfig.uri(path),
            headers: _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Error de conexión con el servidor.');
    }
  }

  static Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final response = await http
          .delete(ApiConfig.uri(path, queryParams), headers: _headers())
          .timeout(_requestTimeout);
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Error de conexión con el servidor.');
    }
  }

  static Future<Map<String, dynamic>> multipartPost(
    String path, {
    required Map<String, String> fields,
    Uint8List? fileBytes,
    String fileFieldName = 'avatar',
    String? filename,
  }) =>
      _multipart(
        'POST',
        path,
        fields: fields,
        fileBytes: fileBytes,
        fileFieldName: fileFieldName,
        filename: filename,
      );

  static Future<Map<String, dynamic>> multipartPut(
    String path, {
    required Map<String, String> fields,
    Uint8List? fileBytes,
    String fileFieldName = 'avatar',
    String? filename,
  }) =>
      _multipart(
        'PUT',
        path,
        fields: fields,
        fileBytes: fileBytes,
        fileFieldName: fileFieldName,
        filename: filename,
      );

  static Future<Map<String, dynamic>> _multipart(
    String method,
    String path, {
    required Map<String, String> fields,
    Uint8List? fileBytes,
    String fileFieldName = 'avatar',
    String? filename,
  }) async {
    try {
      final request = http.MultipartRequest(method, ApiConfig.uri(path));
      request.headers.addAll({
        'Accept': 'application/json',
        'X-Client-Platform': kIsWeb ? 'web' : 'mobile',
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
      });
      request.fields.addAll(fields);
      if (fileBytes != null && fileBytes.isNotEmpty) {
        request.files.add(
          http.MultipartFile.fromBytes(
            fileFieldName,
            fileBytes,
            filename: (filename != null && filename.trim().isNotEmpty)
                ? filename.trim()
                : '$fileFieldName.jpg',
          ),
        );
      }
      final streamed = await request.send().timeout(const Duration(seconds: 25));
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(0, 'Error de conexión al subir la imagen.');
    }
  }

  static Map<String, dynamic> _handleResponse(http.Response response) {
    Map<String, dynamic> decoded = {};
    if (response.body.isNotEmpty) {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) {
        decoded = raw;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final errorMessage = (decoded['error'] ?? decoded['message'] ?? 'Error HTTP ${response.statusCode}').toString();
    throw ApiException(response.statusCode, errorMessage, decoded);
  }
}
