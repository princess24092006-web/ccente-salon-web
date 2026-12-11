import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../services/auth_service.dart';

/// Puerta de registro / inicio de sesión en pantalla completa (diseño CCente Salon Spa).
/// Conserva el contexto de la acción pendiente (cita seleccionada, etc.) y devuelve `true`
/// si la usuaria inicia sesión o se registra con éxito.
Future<bool> ensureAuthenticated(
  BuildContext context, {
  String actionTitle = 'Inicia sesión para continuar',
  String? actionSummary,
  int? preferredSedeId,
}) async {
  if (AuthService.isAuthenticated) return true;

  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => LoginScreen(
        returnOnAuthSuccess: true,
        pendingSummary: actionSummary,
      ),
    ),
  );
  return ok == true;
}
