import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_ccente/config/api_config.dart';
import 'package:app_ccente/config/app_theme.dart';
import 'package:app_ccente/main.dart';
import 'package:app_ccente/models/fidelidad_model.dart';
import 'package:app_ccente/models/servicio_model.dart';
import 'package:app_ccente/models/usuario_model.dart';
import 'package:app_ccente/modules/fidelidad/admin_fidelidad_tab.dart';
import 'package:app_ccente/modules/fidelidad/fidelidad_readonly_card.dart';
import 'package:app_ccente/screens/admin_dashboard_screen.dart';
import 'package:app_ccente/screens/cliente_home_screen.dart';
import 'package:app_ccente/screens/editar_perfil_screen.dart';
import 'package:app_ccente/screens/estilista_agenda_screen.dart';
import 'package:app_ccente/screens/gestion_calendario_screen.dart';
import 'package:app_ccente/screens/login_screen.dart';
import 'package:app_ccente/screens/register_screen.dart';
import 'package:app_ccente/screens/reservar_cita_screen.dart';
import 'package:app_ccente/screens/role_router.dart';
import 'package:app_ccente/services/auth_service.dart';
import 'package:app_ccente/widgets/password_strength_indicator.dart';
import 'package:app_ccente/widgets/servicio_card.dart';

void main() {
  testWidgets('Renderiza Splash inicial de CCente Salon Spa', (WidgetTester tester) async {
    await tester.pumpWidget(const CcenteSalonApp());
    expect(find.text('CENTE'), findsOneWidget);
    expect(find.text('Ingresar a CCente Spa'), findsOneWidget);
  });

  test('Enruta cada rol y bloquea ADMIN en APK/móvil dejando ADMIN solo para web', () {
    final admin = Usuario.fromJson({
      'id': 1,
      'nombre_completo': 'Admin Principal',
      'email': 'admin@ccente.pe',
      'rol': 'ADMINISTRADOR',
    });
    expect(admin.rol, 'ADMIN');
    expect(admin.isAdmin, isTrue);
    expect(screenForRole(admin, isWeb: false), isA<AdminWebOnlyScreen>());
    expect(screenForRole(admin, isWeb: true), isA<AdminDashboardScreen>());

    final asistente = Usuario.fromJson({
      'id': 2,
      'nombre_completo': 'Recepcion',
      'email': 'asistente@ccente.pe',
      'rol': 'ASISTENTE',
    });
    expect(screenForRole(asistente, isWeb: false), isA<GestionCalendarioScreen>());

    final estilista = Usuario.fromJson({
      'id': 3,
      'nombre_completo': 'Sandra',
      'email': 'sandra@ccentesalon.com',
      'rol': 'ESTILISTA',
    });
    expect(screenForRole(estilista, isWeb: false), isA<EstilistaAgendaScreen>());

    final cliente = Usuario.fromJson({
      'id': 4,
      'nombre_completo': 'Lucia',
      'email': 'lucia@ccente.pe',
      'rol': 'CLIENTA',
    });
    expect(cliente.rol, 'CLIENTE');
    expect(screenForRole(cliente, isWeb: false), isA<ClienteHomeScreen>());
  });

  testWidgets('LoginScreen en APK oculta Admin y restringe Google/registro a Clienta',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const LoginScreen(isWeb: false),
      ),
    );

    expect(find.text('Admin'), findsNothing);
    expect(find.text('Clienta'), findsOneWidget);
    expect(find.text('Estilista'), findsOneWidget);
    expect(find.text('Asistente'), findsOneWidget);
    expect(find.text('Continuar con Google'), findsOneWidget);
    expect(find.text('Regístrate aquí'), findsOneWidget);

    await tester.tap(find.text('Estilista'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar con Google'), findsNothing);
    expect(find.text('Regístrate aquí'), findsNothing);

    await tester.tap(find.text('Asistente'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar con Google'), findsNothing);
    expect(find.text('Regístrate aquí'), findsNothing);
  });

  testWidgets('FidelidadReadonlyCard muestra progreso sin controles de marcación',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const Scaffold(
          body: FidelidadReadonlyCard(
            cuenta: FidelidadCuenta(
              clienteId: 10,
              sellosActuales: 4,
              sellosTotales: 10,
              canjesTotales: 1,
              metaSellos: 6,
            ),
          ),
        ),
      ),
    );

    expect(find.text('4 / 6 sellos'), findsOneWidget);
    expect(find.textContaining('Marcar'), findsNothing);
    expect(find.textContaining('Canjear'), findsNothing);
  });

  testWidgets('AdminFidelidadTab bloquea UI si el usuario actual no es ADMIN',
      (WidgetTester tester) async {
    AuthService.currentUser = const Usuario(
      id: 2,
      nombreCompleto: 'Recepcion',
      email: 'asistente@ccente.pe',
      telefono: '999999999',
      rol: 'ASISTENTE',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const Scaffold(
          body: AdminFidelidadTab(sedes: []),
        ),
      ),
    );

    expect(
      find.text('Acceso restringido exclusivamente al rol ADMINISTRADOR.'),
      findsOneWidget,
    );
    expect(find.text('Marcar / Canjear'), findsNothing);
    AuthService.logout();
  });

  test('ApiConfig.resolveMediaUrl resuelve rutas relativas y URLs absolutas', () {
    ApiConfig.customBaseUrl = 'http://10.0.2.2:3000/api/';
    expect(ApiConfig.baseUrl, 'http://10.0.2.2:3000/api');
    expect(
      ApiConfig.resolveMediaUrl('/uploads/avatars/a1.jpg'),
      'http://10.0.2.2:3000/uploads/avatars/a1.jpg',
    );
    expect(
      ApiConfig.resolveMediaUrl('https://lh3.googleusercontent.com/photo.jpg'),
      'https://lh3.googleusercontent.com/photo.jpg',
    );
    expect(ApiConfig.resolveMediaUrl(null), isNull);
    ApiConfig.customBaseUrl = null;
  });

  testWidgets('EditarPerfilScreen funciona para ESTILISTA/ASISTENTE y bloquea ADMIN en móvil',
      (WidgetTester tester) async {
    AuthService.currentUser = const Usuario(
      id: 3,
      nombreCompleto: 'Sandra Torres',
      email: 'sandra@ccentesalon.com',
      telefono: '987654321',
      rol: 'ESTILISTA',
      sedeId: 1,
      sedeNombre: 'Centro',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const EditarPerfilScreen(),
      ),
    );

    expect(find.text('Editar Perfil'), findsOneWidget);
    expect(find.text('Cambiar foto de perfil'), findsOneWidget);
    expect(find.text('Guardar Cambios'), findsOneWidget);
    expect(find.text('Sandra Torres'), findsOneWidget);

    AuthService.currentUser = const Usuario(
      id: 1,
      nombreCompleto: 'Admin',
      email: 'admin@ccente.pe',
      telefono: '999999999',
      rol: 'ADMIN',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const EditarPerfilScreen(),
      ),
    );

    expect(find.text('Dashboard Exclusivo para Web'), findsOneWidget);
    AuthService.logout();
  });

  testWidgets('ServicioCard muestra fallback limpio y soporta imagenUrl del backend',
      (WidgetTester tester) async {
    const srvSinFoto = Servicio(
      id: 1,
      nombre: 'Alisado Orgánico',
      categoria: 'Alisados',
      descripcion: 'Tratamiento capilar sin formol',
      precioBase: 180,
      duracionBaseMin: 120,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: Scaffold(
          body: ServicioCard(
            servicio: srvSinFoto,
            onReservar: () {},
          ),
        ),
      ),
    );
    expect(find.text('Alisado Orgánico'), findsOneWidget);
    expect(find.byType(Image), findsNothing);

    const srvConFoto = Servicio(
      id: 2,
      nombre: 'Botox Capilar',
      categoria: 'Tratamientos',
      descripcion: 'Reparación intensiva',
      precioBase: 120,
      duracionBaseMin: 60,
      imagenUrl: '/uploads/servicios/botox.webp',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: Scaffold(
          body: ServicioCard(
            servicio: srvConFoto,
            onReservar: () {},
          ),
        ),
      ),
    );
    expect(find.text('Botox Capilar'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('PasswordStrengthIndicator evalúa Baja, Media y Alta según estándares',
      (WidgetTester tester) async {
    expect(evaluatePasswordStrength('abc').label, 'Baja');
    expect(evaluatePasswordStrength('abc').meetsStandards, isFalse);

    expect(evaluatePasswordStrength('Abcdef12').label, 'Media');
    expect(evaluatePasswordStrength('Abcdef12').meetsStandards, isFalse);

    expect(evaluatePasswordStrength('Ccente#2026').label, 'Alta');
    expect(evaluatePasswordStrength('Ccente#2026').meetsStandards, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const Scaffold(
          body: Column(
            children: [
              PasswordStrengthIndicator(password: 'abc'),
              PasswordStrengthIndicator(password: 'Abcdef12'),
              PasswordStrengthIndicator(password: 'Ccente#2026'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Baja'), findsOneWidget);
    expect(find.text('Media'), findsOneWidget);
    expect(find.text('Alta'), findsOneWidget);
  });

  testWidgets('FidelidadReadonlyCard muestra sede independiente sin controles de edición',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const Scaffold(
          body: FidelidadReadonlyCard(
            sedeNombre: 'El Tambo',
            cuenta: FidelidadCuenta(
              clienteId: 6,
              sedeId: 2,
              sedeNombre: 'El Tambo',
              sellosActuales: 1,
              sellosTotales: 1,
              canjesTotales: 0,
              metaSellos: 10,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Sellos Capilares · Sede El Tambo'), findsOneWidget);
    expect(find.text('1 / 10 sellos'), findsOneWidget);
    expect(find.textContaining('independiente'), findsOneWidget);
  });

  testWidgets('ReservarCitaScreen renderiza en pantalla móvil estrecha sin desbordamientos',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const sedes = [
      Sede(id: 1, nombre: 'Centro', direccion: 'Zona Centro, Huancayo'),
      Sede(id: 2, nombre: 'El Tambo', direccion: 'Jr. Libertad 330 – El Tambo'),
    ];
    const srv = Servicio(
      id: 1,
      nombre: 'Laceado Profesional',
      categoria: 'Alisados',
      descripcion: 'Alisado orgánico sin formol',
      precioBase: 150,
      duracionBaseMin: 59,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const ReservarCitaScreen(
          servicio: srv,
          serviciosDisponibles: [srv],
          sedes: sedes,
          sedeInicial: Sede(id: 1, nombre: 'Centro', direccion: 'Zona Centro, Huancayo'),
          permitirCambiarServicio: true,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Laceado Profesional'), findsOneWidget);
    expect(find.text('Cualquiera disponible'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('FidelidadDetalle parsea notificaciones de canje y usa 5 sellos por defecto', () {
    final detalle = FidelidadDetalle.fromJson({
      'cliente': {'nombre_completo': 'Valeria'},
      'cuenta': {'cliente_id': 7, 'sellos_actuales': 2},
      'notificaciones': [
        {
          'id': 11,
          'cliente_id': 7,
          'sede_id': 1,
          'sede_nombre': 'Centro',
          'tipo': 'FIDELIDAD_CANJE',
          'titulo': 'Tarjeta Canjeada',
          'mensaje': 'TU TARJETA YA FUE CANJEADA',
          'leida': false,
        },
      ],
      'no_leidas': 1,
    });
    expect(detalle.cuenta.metaSellos, 5);
    expect(detalle.noLeidas, 1);
    expect(detalle.notificaciones.length, 1);
    expect(detalle.notificaciones.first.mensaje, 'TU TARJETA YA FUE CANJEADA');
  });

  testWidgets('FidelidadReadonlyCard usa 5 sellos por defecto cuando cuenta es null',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const Scaffold(
          body: FidelidadReadonlyCard(sedeNombre: 'Centro'),
        ),
      ),
    );
    expect(find.text('0 / 5 sellos'), findsOneWidget);
  });

  testWidgets('RegisterScreen muestra toggle de contraseña, nivel Baja/Media/Alta y verificación Google',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const RegisterScreen(),
      ),
    );

    expect(find.text('Celular / WhatsApp * (obligatorio)'), findsOneWidget);
    expect(find.text('Número de DNI * (obligatorio)'), findsOneWidget);
    expect(find.text('Verificar / Registrarse con Google'), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    expect(find.text('Baja'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    final passField = find.widgetWithText(TextFormField, 'Contraseña segura *');
    await tester.enterText(passField, 'Abcdef12');
    await tester.pump();
    expect(find.text('Media'), findsOneWidget);

    await tester.enterText(passField, 'Ccente#2026');
    await tester.pump();
    expect(find.text('Alta'), findsOneWidget);
  });

  testWidgets('LoginScreen exige DNI obligatorio y AuthService.isValidDni valida 8 dígitos',
      (WidgetTester tester) async {
    expect(AuthService.isValidDni('71234567'), isTrue);
    expect(AuthService.isValidDni('00000000'), isFalse);
    expect(AuthService.isValidDni('1234567'), isFalse);

    final parsed = Usuario.fromJson({
      'id': 99,
      'nombre_completo': 'Camila',
      'email': 'camila@gmail.com',
      'telefono': '964111222',
      'dni': '71234567',
      'rol': 'CLIENTE',
    });
    expect(parsed.dni, '71234567');

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkLuxuryTheme,
        home: const LoginScreen(isWeb: false),
      ),
    );
    expect(find.text('Número de DNI *'), findsOneWidget);
  });
}
