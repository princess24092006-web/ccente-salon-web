import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../config/api_config.dart';
import '../models/usuario_model.dart';
import 'api_client.dart';

class EmailCheckResult {
  final bool validFormat;
  final bool exists;
  final bool registeredWithGoogle;
  final bool isGoogleDomain;
  final bool? hasGoogleMx;
  final String message;

  const EmailCheckResult({
    required this.validFormat,
    required this.exists,
    required this.registeredWithGoogle,
    required this.isGoogleDomain,
    this.hasGoogleMx,
    required this.message,
  });

  factory EmailCheckResult.fromJson(Map<String, dynamic> json) {
    return EmailCheckResult(
      validFormat: json['valid_format'] == true,
      exists: json['exists'] == true,
      registeredWithGoogle: json['registered_with_google'] == true,
      isGoogleDomain: json['is_google_domain'] == true,
      hasGoogleMx: json['has_google_mx'] is bool ? json['has_google_mx'] as bool : null,
      message: (json['message'] ?? '').toString(),
    );
  }
}

class AuthService {
  AuthService._();

  static Usuario? currentUser;
  static Future<void>? _googleInitFuture;

  static bool get isGuest => currentUser == null;
  static bool get isAuthenticated => currentUser != null;

  static String normalizeDni(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  static bool isValidDni(String raw) {
    final d = normalizeDni(raw);
    if (!RegExp(r'^\d{8}$').hasMatch(d)) return false;
    return !RegExp(r'^0+$').hasMatch(d);
  }

  static Future<EmailCheckResult> checkEmail(String email) async {
    final data = await ApiClient.get(
      '/auth/check-email',
      queryParams: {'email': email.trim().toLowerCase()},
    );
    return EmailCheckResult.fromJson(data);
  }

  static Future<void> _ensureGoogleInitialized() {
    return _googleInitFuture ??= GoogleSignIn.instance.initialize(
      clientId: kIsWeb ? ApiConfig.googleWebClientId : null,
      serverClientId: kIsWeb ? null : ApiConfig.googleWebClientId,
    );
  }

  static Future<Usuario> login({
    required String identifier,
    required String dni,
    required String password,
    bool isWeb = kIsWeb,
  }) async {
    final data = await ApiClient.post(
      '/auth/login',
      body: {
        'email': identifier.trim(),
        'dni': normalizeDni(dni),
        'password': password,
        'client_platform': isWeb ? 'web' : 'mobile',
      },
    );
    final user = Usuario.fromJson(data['usuario'] as Map<String, dynamic>);
    if (!isWeb && user.isAdmin) {
      logout();
      throw ApiException(
        403,
        'El dashboard administrativo se gestiona exclusivamente desde la versión web.',
      );
    }
    ApiClient.token = data['token']?.toString();
    currentUser = user;
    return user;
  }

  static Future<Usuario> register({
    required String nombreCompleto,
    required String dni,
    required String email,
    required String telefono,
    required String password,
    int? sedeId,
  }) async {
    final data = await ApiClient.post(
      '/auth/register',
      body: {
        'nombre_completo': nombreCompleto.trim(),
        'dni': normalizeDni(dni),
        'email': email.trim(),
        'telefono': telefono.trim(),
        'password': password,
        'sede_id': sedeId,
      },
    );
    final user = Usuario.fromJson(data['usuario'] as Map<String, dynamic>);
    if (!user.isCliente) {
      logout();
      throw ApiException(
        403,
        'El registro público es exclusivo para cuentas de clienta.',
      );
    }
    ApiClient.token = data['token']?.toString();
    currentUser = user;
    return user;
  }

  /// Abre el selector nativo de cuentas de Google (exclusivo CLIENTE),
  /// obtiene el idToken y lo verifica contra POST /api/auth/google.
  /// Devuelve `null` si el usuario cancela la selección de cuenta.
  static Future<Usuario?> signInWithNativeGoogle({int? sedeId}) async {
    try {
      await _ensureGoogleInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        throw ApiException(
          400,
          'El selector nativo de Google está disponible en Android/iOS. Ingresa con tu correo y contraseña.',
        );
      }

      // Permite elegir cuenta nuevamente si existía una sesión previa en caché.
      await GoogleSignIn.instance.signOut().catchError((_) {});

      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );

      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.trim().isEmpty) {
        throw ApiException(
          400,
          'Google no entregó el token de identidad (idToken). Verifica la configuración de OAuth y SHA-1.',
        );
      }

      return await loginWithGoogleIdToken(idToken: idToken, sedeId: sedeId);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw ApiException(0, _mapGoogleSignInException(e));
    }
  }

  static Future<Usuario> loginWithGoogleIdToken({
    required String idToken,
    int? sedeId,
  }) async {
    final data = await ApiClient.post(
      '/auth/google',
      body: {
        'id_token': idToken,
        'sede_id': ?sedeId,
      },
    );
    final user = Usuario.fromJson(data['usuario'] as Map<String, dynamic>);
    if (!user.isCliente) {
      logout();
      throw ApiException(
        403,
        'El acceso con Google es exclusivo para cuentas de clienta.',
      );
    }
    ApiClient.token = data['token']?.toString();
    currentUser = user;
    return user;
  }

  static String _mapGoogleSignInException(GoogleSignInException e) {
    switch (e.code) {
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return 'Error de configuración de Google Sign-In en el dispositivo. Verifica el SHA-1 y Web Client ID.';
      case GoogleSignInExceptionCode.uiUnavailable:
        return 'No se pudo abrir el selector de cuentas de Google en este momento.';
      case GoogleSignInExceptionCode.canceled:
      case GoogleSignInExceptionCode.interrupted:
        return 'Selección de cuenta Google cancelada.';
      default:
        final desc = e.description?.trim();
        return (desc != null && desc.isNotEmpty)
            ? 'No se pudo iniciar sesión con Google: $desc'
            : 'No se pudo completar el inicio de sesión con Google.';
    }
  }

  static Future<Usuario> updateProfile({
    required String nombreCompleto,
    String? dni,
    required String telefono,
    int? sedeId,
    Uint8List? avatarBytes,
    String? avatarFilename,
  }) async {
    if (!kIsWeb && currentUser?.isAdmin == true) {
      throw ApiException(
        403,
        'El perfil administrativo se gestiona exclusivamente desde la versión web.',
      );
    }

    final fields = <String, String>{
      'nombre_completo': nombreCompleto.trim(),
      if (dni != null && normalizeDni(dni).isNotEmpty) 'dni': normalizeDni(dni),
      'telefono': telefono.trim().isEmpty ? '000000000' : telefono.trim(),
      if (currentUser?.isCliente == true && sedeId != null)
        'sede_id': sedeId.toString(),
    };

    final data = await ApiClient.multipartPut(
      '/profile',
      fields: fields,
      fileBytes: avatarBytes,
      fileFieldName: 'avatar',
      filename: avatarFilename,
    );
    final updated = Usuario.fromJson(data['usuario'] as Map<String, dynamic>);
    currentUser = updated;
    return updated;
  }

  static Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (!kIsWeb && currentUser?.isAdmin == true) {
      throw ApiException(
        403,
        'El cambio de contraseña administrativo se gestiona exclusivamente desde la versión web.',
      );
    }

    final data = await ApiClient.put(
      '/profile/password',
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
    return (data['message'] ?? 'Contraseña actualizada correctamente.').toString();
  }

  static void logout() {
    ApiClient.token = null;
    currentUser = null;
    if (_googleInitFuture != null) {
      unawaited(GoogleSignIn.instance.signOut().catchError((_) {}));
    }
  }
}
