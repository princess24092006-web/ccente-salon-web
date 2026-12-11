import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/usuario_model.dart';
import '../services/auth_service.dart';
import '../widgets/ccente_brand.dart';
import 'admin_dashboard_screen.dart';
import 'cliente_home_screen.dart';
import 'estilista_agenda_screen.dart';
import 'gestion_calendario_screen.dart';
import 'login_screen.dart';

Widget screenForRole(Usuario usuario, {bool isWeb = kIsWeb}) {
  switch (Usuario.normalizeRole(usuario.rol)) {
    case 'ESTILISTA':
      return const EstilistaAgendaScreen();
    case 'ASISTENTE':
      return const GestionCalendarioScreen();
    case 'ADMIN':
      return isWeb ? const AdminDashboardScreen() : const AdminWebOnlyScreen();
    case 'CLIENTE':
    default:
      return const ClienteHomeScreen();
  }
}

void navigateByRole(BuildContext context, Usuario usuario, {bool isWeb = kIsWeb}) {
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => screenForRole(usuario, isWeb: isWeb)),
    (route) => false,
  );
}

class AdminWebOnlyScreen extends StatelessWidget {
  const AdminWebOnlyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgCharcoal,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: AppTheme.goldPrimary.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CcenteLogoFrame(scale: 0.72),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.goldPrimary.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.desktop_windows_rounded,
                        color: AppTheme.goldLight,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Dashboard Exclusivo para Web',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'El acceso administrativo y la gestión del panel de control de CCente Salon Spa se encuentran reservados para la versión web. En la app móvil están habilitados los perfiles Clienta, Estilista y Asistente.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.mutedText,
                        fontSize: 13.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          AuthService.logout();
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (_) => const LoginScreen()),
                            (route) => false,
                          );
                        },
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('Volver al Inicio de Sesión'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
