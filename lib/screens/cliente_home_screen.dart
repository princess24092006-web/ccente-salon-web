import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/cita_model.dart';
import '../models/fidelidad_model.dart';
import '../models/servicio_model.dart';
import '../models/usuario_model.dart';
import '../modules/fidelidad/fidelidad_readonly_card.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';
import '../services/citas_service.dart';
import '../services/fidelidad_service.dart';
import '../services/whatsapp_helper.dart';
import '../widgets/auth_gate_modal.dart';
import '../widgets/ccente_brand.dart';
import '../widgets/cita_card.dart';
import '../widgets/promo_carousel.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/servicio_card.dart';
import 'editar_perfil_screen.dart';
import 'login_screen.dart';
import 'reservar_cita_screen.dart';
import 'role_router.dart';

class ClienteHomeScreen extends StatefulWidget {
  const ClienteHomeScreen({super.key});

  @override
  State<ClienteHomeScreen> createState() => _ClienteHomeScreenState();
}

class _ClienteHomeScreenState extends State<ClienteHomeScreen> {
  // 0: Inicio, 1: Reservar (acceso rápido), 2: Mi Agenda, 3: Perfil
  int _tabIndex = 0;

  List<Sede> _sedes = [];
  Sede? _sedeSeleccionada;
  List<Promocion> _promociones = [];
  List<Servicio> _servicios = [];
  List<Cita> _misCitas = [];
  FidelidadCuenta? _fidelidadCuenta;
  List<FidelidadNotificacion> _fidelidadNotificaciones = [];
  List<FidelidadMovimiento> _fidelidadMovimientos = [];
  int _noLeidas = 0;

  String _categoriaFiltro = 'Todas';
  String _perfilEstadoFiltro = 'TODAS';
  bool _perfilSoloHoy = false;
  bool _loadingCatalogo = true;
  bool _loadingCitas = false;
  bool _loadingFidelidad = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  Future<void> _initLoad() async {
    setState(() {
      _loadingCatalogo = true;
      _error = null;
    });
    try {
      final sedes = await CatalogoService.getSedes();
      final userSedeId = AuthService.currentUser?.sedeId;
      Sede? initialSede;
      if (sedes.isNotEmpty) {
        initialSede = sedes.firstWhere(
          (s) => s.id == userSedeId,
          orElse: () => sedes.first,
        );
      }
      final results = await Future.wait([
        CatalogoService.getServicios(sedeId: initialSede?.id),
        CatalogoService.getPromociones(sedeId: initialSede?.id),
      ]);
      final servicios = results[0] as List<Servicio>;
      final promos = results[1] as List<Promocion>;

      if (!mounted) return;
      setState(() {
        _sedes = sedes;
        _sedeSeleccionada = initialSede;
        _servicios = servicios;
        _promociones = promos;
        if (_categoriaFiltro != 'Todas' &&
            !servicios.any((s) => s.categoria == _categoriaFiltro)) {
          _categoriaFiltro = 'Todas';
        }
      });
      if (AuthService.isAuthenticated) {
        await _cargarMisCitas();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingCatalogo = false);
    }
  }

  Future<void> _cambiarSede(Sede sede) async {
    setState(() => _sedeSeleccionada = sede);
    try {
      final results = await Future.wait([
        CatalogoService.getPromociones(sedeId: sede.id),
        CatalogoService.getServicios(sedeId: sede.id),
      ]);
      if (!mounted) return;
      setState(() {
        _promociones = results[0] as List<Promocion>;
        _servicios = results[1] as List<Servicio>;
        if (_categoriaFiltro != 'Todas' &&
            !_servicios.any((s) => s.categoria == _categoriaFiltro)) {
          _categoriaFiltro = 'Todas';
        }
      });
      if (AuthService.isAuthenticated) {
        await _cargarFidelidad(sedeId: sede.id);
      }
    } catch (_) {}
  }

  Future<void> _cargarFidelidad({int? sedeId}) async {
    if (AuthService.isGuest) {
      setState(() {
        _fidelidadCuenta = null;
        _fidelidadNotificaciones = [];
        _fidelidadMovimientos = [];
        _noLeidas = 0;
      });
      return;
    }
    setState(() => _loadingFidelidad = true);
    try {
      final fidelidad = await FidelidadService.getMiProgreso(
        sedeId: sedeId ?? _sedeSeleccionada?.id,
      );
      if (!mounted) return;
      setState(() {
        _fidelidadCuenta = fidelidad.cuenta;
        _fidelidadNotificaciones = fidelidad.notificaciones;
        _fidelidadMovimientos = fidelidad.movimientos;
        _noLeidas = fidelidad.noLeidas;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingFidelidad = false);
    }
  }

  Future<void> _cargarMisCitas() async {
    if (AuthService.isGuest) {
      setState(() {
        _misCitas = [];
        _fidelidadCuenta = null;
        _fidelidadNotificaciones = [];
        _fidelidadMovimientos = [];
        _noLeidas = 0;
      });
      return;
    }
    setState(() {
      _loadingCitas = true;
      _loadingFidelidad = true;
    });
    try {
      final citasFuture = CitasService.getMisCitas();
      Future<FidelidadDetalle?> fidelidadFuture =
          FidelidadService.getMiProgreso(sedeId: _sedeSeleccionada?.id)
              .then<FidelidadDetalle?>((d) => d)
              .catchError((_) => null);
      final citas = await citasFuture;
      final fidelidad = await fidelidadFuture;
      if (!mounted) return;
      setState(() {
        _misCitas = citas;
        _fidelidadCuenta = fidelidad?.cuenta;
        _fidelidadNotificaciones = fidelidad?.notificaciones ?? [];
        _fidelidadMovimientos = fidelidad?.movimientos ?? [];
        _noLeidas = fidelidad?.noLeidas ?? 0;
      });
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() {
          _loadingCitas = false;
          _loadingFidelidad = false;
        });
      }
    }
  }

  Future<void> _marcarNotificacionesLeidas() async {
    if (AuthService.isGuest || _noLeidas == 0) return;
    try {
      await FidelidadService.marcarNotificacionesLeidas();
      if (!mounted) return;
      setState(() {
        _noLeidas = 0;
        _fidelidadNotificaciones = _fidelidadNotificaciones
            .map(
              (n) => FidelidadNotificacion(
                id: n.id,
                clienteId: n.clienteId,
                sedeId: n.sedeId,
                sedeNombre: n.sedeNombre,
                tipo: n.tipo,
                titulo: n.titulo,
                mensaje: n.mensaje,
                leida: true,
                createdAt: n.createdAt,
              ),
            )
            .toList();
      });
    } catch (_) {}
  }

  String _formatFechaCorta(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw.trim());
    if (dt == null) return raw;
    final local = dt.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd/$mm/${local.year} $hh:$min';
  }

  Future<void> _abrirBandejaNotificaciones() async {
    if (AuthService.isGuest) {
      _abrirMenuGestionPerfil();
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.notifications_active_outlined, color: AppTheme.goldLight),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Notificaciones y Bitácora',
                      style: TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_noLeidas > 0)
                    TextButton(
                      onPressed: () async {
                        await _marcarNotificacionesLeidas();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Marcar leídas'),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  children: [
                    if (_fidelidadNotificaciones.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'Aún no tienes notificaciones de canje de tarjeta.',
                          style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
                        ),
                      )
                    else
                      ..._fidelidadNotificaciones.map(
                        (n) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: n.leida
                                  ? AppTheme.borderSubtle
                                  : AppTheme.emeraldOk.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.card_giftcard_rounded,
                                    size: 16,
                                    color: n.leida ? AppTheme.goldLight : AppTheme.emeraldOk,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      n.titulo,
                                      style: const TextStyle(
                                        color: AppTheme.ivoryText,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  if (!n.leida)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.emeraldBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'NUEVO',
                                        style: TextStyle(
                                          color: AppTheme.emeraldOk,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                n.mensaje,
                                style: const TextStyle(
                                  color: AppTheme.goldLight,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${n.sedeNombre != null ? 'Sede ${n.sedeNombre} · ' : ''}${_formatFechaCorta(n.createdAt)}',
                                style: const TextStyle(color: AppTheme.mutedText, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_fidelidadMovimientos.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'BITÁCORA DE SELLOS Y CANJES',
                        style: TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ..._fidelidadMovimientos.take(8).map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Icon(
                                m.cantidad > 0
                                    ? Icons.verified_rounded
                                    : Icons.redeem_rounded,
                                size: 15,
                                color: m.cantidad > 0 ? AppTheme.goldPrimary : AppTheme.emeraldOk,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${m.cantidad > 0 ? '+${m.cantidad}' : '${m.cantidad}'} sello · ${m.nota ?? m.tipo}',
                                  style: const TextStyle(color: AppTheme.ivoryText, fontSize: 12),
                                ),
                              ),
                              Text(
                                _formatFechaCorta(m.createdAt),
                                style: const TextStyle(color: AppTheme.mutedText, fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await _marcarNotificacionesLeidas();
  }

  Future<void> _irAReservar(
    Servicio servicio, {
    Promocion? promo,
    bool permitirCambiarServicio = false,
  }) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReservarCitaScreen(
          servicio: servicio,
          serviciosDisponibles: _servicios,
          sedes: _sedes,
          sedeInicial: _sedeSeleccionada,
          promocion: promo,
          permitirCambiarServicio: permitirCambiarServicio,
        ),
      ),
    );
    if (result == true) {
      await _cargarMisCitas();
      if (mounted) setState(() => _tabIndex = 2);
    } else if (mounted) {
      setState(() {});
    }
  }

  Future<void> _aprovecharPromocion(Promocion promo) async {
    if (_servicios.isEmpty) return;
    Servicio servicioObjetivo = _servicios.first;
    var permitirCambio = true;
    if (promo.servicioId != null) {
      final match = _servicios.where((s) => s.id == promo.servicioId).toList();
      if (match.isNotEmpty) {
        servicioObjetivo = match.first;
        permitirCambio = false;
      }
    }
    await _irAReservar(
      servicioObjetivo,
      promo: promo,
      permitirCambiarServicio: permitirCambio,
    );
  }

  void _mostrarDetalleServicio(Servicio srv) {
    final mediaUrl = ApiConfig.resolveMediaUrl(srv.imagenUrl);
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (mediaUrl != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.network(
                    mediaUrl,
                    width: double.infinity,
                    height: 160,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        height: 160,
                        color: AppTheme.surfaceElevated,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppTheme.goldPrimary,
                        ),
                      );
                    },
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Text(
                srv.categoria.toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.goldPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                srv.nombre,
                style: const TextStyle(
                  color: AppTheme.ivoryText,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                srv.descripcion.isEmpty
                    ? 'Tratamiento capilar de alta gama con insumos orgánicos libres de formol.'
                    : srv.descripcion,
                style: const TextStyle(color: AppTheme.mutedText, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 17, color: AppTheme.goldLight),
                  const SizedBox(width: 6),
                  Text('${srv.duracionBaseMin} minutos',
                      style: const TextStyle(color: AppTheme.ivoryText)),
                  const Spacer(),
                  Text(
                    'S/ ${srv.precioBase.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppTheme.goldLight,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _irAReservar(srv);
                  },
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: const Text('Elegir Fecha y Horario'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _cancelarCita(Cita cita) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar Cita'),
        content: Text('¿Deseas cancelar tu cita de "${cita.servicioNombre}" el ${cita.fechaCita}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimsonErr,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await CitasService.actualizarEstado(cita.id, 'CANCELADA');
      await _cargarMisCitas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cita cancelada correctamente.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    }
  }

  Future<void> _handleAuthAction() async {
    if (AuthService.isGuest) {
      final ok = await ensureAuthenticated(
        context,
        actionTitle: 'Inicia sesión o regístrate en CCente',
        preferredSedeId: _sedeSeleccionada?.id,
      );
      if (ok && mounted) {
        final user = AuthService.currentUser!;
        if (user.rol != 'CLIENTE') {
          navigateByRole(context, user);
          return;
        }
        setState(() {});
        _cargarMisCitas();
      }
    } else {
      AuthService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categorias = <String>{'Todas', ..._servicios.map((s) => s.categoria)}.toList();
    final serviciosFiltrados = _categoriaFiltro == 'Todas'
        ? _servicios
        : _servicios.where((s) => s.categoria == _categoriaFiltro).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CcenteTopHeader(
              sedeNombre: _sedeSeleccionada?.nombre,
              sedes: _sedes,
              onSelectSede: _cambiarSede,
              onAvatarTap: () {
                setState(() => _tabIndex = 3);
                _cargarMisCitas();
              },
            ),
            Expanded(
              child: ResponsiveContentFrame(
                maxWidth: 1120,
                child: switch (_tabIndex) {
                  0 => _buildCarteleraTab(categorias, serviciosFiltrados),
                  1 => _buildReservarQuickTab(),
                  2 => _buildMisCitasTab(),
                  _ => _buildPerfilTab(),
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          if (idx == 1 && _servicios.isNotEmpty) {
            _irAReservar(_servicios.first, permitirCambiarServicio: true);
            return;
          }
          setState(() => _tabIndex = idx);
          if (idx == 2 || idx == 3) _cargarMisCitas();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa_rounded, color: AppTheme.goldLight),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded, color: AppTheme.goldLight),
            label: 'Reservar',
          ),
          NavigationDestination(
            icon: Icon(Icons.content_cut_outlined),
            selectedIcon: Icon(Icons.content_cut_rounded, color: AppTheme.goldLight),
            label: 'Mi Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded, color: AppTheme.goldLight),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }

  Widget _buildCarteleraTab(List<String> categorias, List<Servicio> serviciosFiltrados) {
    if (_loadingCatalogo) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.goldPrimary),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: AppTheme.mutedText),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              ElevatedButton(onPressed: _initLoad, child: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.goldPrimary,
      onRefresh: _initLoad,
      child: CustomScrollView(
        slivers: [
          // ELIGE TU SEDE EN HUANCAYO + En vivo
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.store_mall_directory_outlined,
                      size: 15, color: AppTheme.goldPrimary),
                  const SizedBox(width: 6),
                  const Text(
                    'ELIGE TU SEDE EN HUANCAYO',
                    style: TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppTheme.goldPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'En vivo',
                    style: TextStyle(
                      color: AppTheme.goldLight,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 68,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _sedes.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, idx) {
                  final sede = _sedes[idx];
                  final selected = _sedeSeleccionada?.id == sede.id;
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _cambiarSede(sede),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 242,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected ? AppTheme.goldPrimary : AppTheme.borderSubtle,
                          width: selected ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppTheme.goldPrimary.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.location_on_outlined,
                                size: 18, color: AppTheme.goldLight),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Sede ${sede.nombre}',
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.ivoryText,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.emeraldBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Abierto',
                                        style: TextStyle(
                                          color: AppTheme.emeraldOk,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  sede.direccion ?? 'Huancayo',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.mutedText,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (selected)
                            const Icon(Icons.check_circle_outline_rounded,
                                size: 17, color: AppTheme.goldLight),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Cartelera Semanal
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 10),
              child: Row(
                children: [
                  Icon(Icons.confirmation_number_outlined,
                      color: AppTheme.goldPrimary, size: 19),
                  SizedBox(width: 7),
                  Text(
                    'Cartelera Semanal',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ivoryText,
                    ),
                  ),
                  Spacer(),
                  Text(
                    'EDICIÓN LIMITADA',
                    style: TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.9,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: PromoCarousel(
              promociones: _promociones,
              onTapPromo: _aprovecharPromocion,
            ),
          ),

          // Categorías de Cartelera
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 8),
              child: Text(
                'CATEGORÍAS DE CARTELERA',
                style: TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 40,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: categorias.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final cat = categorias[idx];
                  final selected = _categoriaFiltro == cat;
                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() => _categoriaFiltro = cat),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? AppTheme.goldPrimary : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: selected ? AppTheme.goldLight : AppTheme.borderSubtle,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: selected ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // EN EXHIBICIÓN -> Tratamientos Estrella
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.movie_creation_outlined,
                          size: 13, color: AppTheme.goldPrimary),
                      SizedBox(width: 5),
                      Text(
                        'EN EXHIBICIÓN',
                        style: TextStyle(
                          color: AppTheme.goldLight,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Text(
                        'Tratamientos Estrella',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: AppTheme.ivoryText,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${serviciosFiltrados.length} tratamientos',
                        style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (serviciosFiltrados.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: Text('No hay servicios en esta categoría.')),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final srv = serviciosFiltrados[index];
                  return ServicioCard(
                    servicio: srv,
                    onVerDetalles: () => _mostrarDetalleServicio(srv),
                    onReservar: () => _irAReservar(srv),
                  );
                },
                childCount: serviciosFiltrados.length,
              ),
            ),

          // Tarjeta final de Asesoría Gratis
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.goldPrimary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.auto_awesome_rounded,
                        color: AppTheme.goldLight, size: 22),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '¿Dudas sobre tu tipo de cabello?',
                    style: TextStyle(
                      color: AppTheme.ivoryText,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Realiza un test fotográfico o consulta gratis con nuestras estilistas certificadas en Huancayo.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.mutedText, fontSize: 12.5, height: 1.35),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      if (_servicios.isNotEmpty) {
                        _irAReservar(_servicios.first, permitirCambiarServicio: true);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                    label: const Text('Asesoría Gratis'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReservarQuickTab() {
    return Center(
      child: ElevatedButton(
        onPressed: _servicios.isEmpty
            ? null
            : () => _irAReservar(_servicios.first, permitirCambiarServicio: true),
        child: const Text('Ir al flujo de reserva'),
      ),
    );
  }

  Widget _buildMisCitasTab() {
    if (AuthService.isGuest) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.4)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_person_rounded, size: 52, color: AppTheme.goldPrimary),
                const SizedBox(height: 14),
                const Text(
                  'Consulta tus reservas VIP',
                  style: TextStyle(
                    color: AppTheme.ivoryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Estás navegando como invitada. Inicia sesión o regístrate con Google o tu correo para ver tu agenda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.mutedText, fontSize: 13.5),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: _handleAuthAction,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Registrarme / Iniciar Sesión'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_loadingCitas) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary));
    }

    if (_misCitas.isEmpty) {
      return RefreshIndicator(
        onRefresh: _cargarMisCitas,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Icon(Icons.event_available_rounded, size: 58, color: AppTheme.goldPrimary),
            SizedBox(height: 12),
            Center(
              child: Text(
                'Aún no tienes citas registradas.',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            SizedBox(height: 6),
            Center(
              child: Text(
                'Explora la Cartelera y agenda tu próximo tratamiento.',
                style: TextStyle(color: AppTheme.mutedText),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.goldPrimary,
      onRefresh: _cargarMisCitas,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 12),
        itemCount: _misCitas.length,
        itemBuilder: (context, index) {
          final cita = _misCitas[index];
          final puedeCancelar = cita.estado == 'PENDIENTE_WHATSAPP' ||
              cita.estado == 'PENDIENTE' ||
              cita.estado == 'CONFIRMADA';
          return CitaCard(
            cita: cita,
            actions: [
              if (cita.estado != 'CANCELADA')
                OutlinedButton.icon(
                  onPressed: () => _enviarRecordatorioWhatsApp(cita),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppTheme.emeraldBg,
                    foregroundColor: AppTheme.emeraldOk,
                    side: BorderSide(color: AppTheme.emeraldOk.withValues(alpha: 0.35)),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                  label: const Text('Recordatorio WhatsApp'),
                ),
              if (puedeCancelar)
                OutlinedButton.icon(
                  onPressed: () => _cancelarCita(cita),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.crimsonErr,
                    side: BorderSide(color: AppTheme.crimsonErr.withValues(alpha: 0.55)),
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 17),
                  label: const Text('Cancelar cita'),
                ),
            ],
          );
        },
      ),
    );
  }

  String _formatAmPm(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final h24 = int.tryParse(parts[0]) ?? 9;
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    return '${h12.toString().padLeft(2, '0')}:${parts[1]} $suffix';
  }

  String _hoyIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  void _verDetalleCita(Cita cita) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ficha de Mi Reserva'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PerfilDetalleRow('Tratamiento', cita.servicioNombre),
            _PerfilDetalleRow('Sede', 'Sede ${cita.sedeNombre}'),
            _PerfilDetalleRow(
              'Horario',
              '${cita.fechaCita} · ${_formatAmPm(cita.horaInicio)} - ${_formatAmPm(cita.horaFin)}',
            ),
            _PerfilDetalleRow(
              'Especialista',
              cita.estilistaNombre ?? 'Cualquiera disponible',
            ),
            _PerfilDetalleRow('Estado', AppTheme.estadoLabel(cita.estado)),
            _PerfilDetalleRow('Total', 'S/ ${cita.montoTotal.toStringAsFixed(2)}'),
            if (cita.notasDiagnostico != null && cita.notasDiagnostico!.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Notas registradas:',
                style: TextStyle(color: AppTheme.goldLight, fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              Text(
                cita.notasDiagnostico!,
                style: const TextStyle(color: AppTheme.ivoryText, fontSize: 13),
              ),
            ],
          ],
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  Future<void> _enviarRecordatorioWhatsApp(Cita cita) async {
    final res = await WhatsappHelper.enviarRecordatorioSalonDesdeClienta(
      cita: cita,
      clientaNombre: AuthService.currentUser?.nombreCompleto,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res.launched
              ? 'Enviando recordatorio automático a WhatsApp 952374060...'
              : 'Recordatorio listo para enviar a 952374060 (copiado al portapapeles).',
        ),
      ),
    );
  }

  Future<void> _abrirEditarPerfil() async {
    if (AuthService.isGuest) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EditarPerfilScreen()),
    );
    if (updated == true && mounted) {
      setState(() {});
    }
  }

  void _abrirMenuGestionPerfil() {
    final user = AuthService.currentUser;
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user == null ? 'Opciones de Invitada' : 'Gestionar Mi Cuenta',
                style: const TextStyle(
                  color: AppTheme.ivoryText,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              if (user != null)
                ListTile(
                  leading: const Icon(Icons.manage_accounts_rounded, color: AppTheme.goldLight),
                  title: const Text('Editar Perfil'),
                  subtitle: const Text('Cambiar foto, nombre, celular o sede'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _abrirEditarPerfil();
                  },
                ),
              ListTile(
                leading: const Icon(Icons.calendar_month_rounded, color: AppTheme.goldLight),
                title: const Text('Nueva Reserva VIP'),
                subtitle: const Text('Elegir servicio, fecha y horario'),
                onTap: () {
                  Navigator.pop(ctx);
                  if (_servicios.isNotEmpty) {
                    _irAReservar(_servicios.first);
                  } else {
                    setState(() => _tabIndex = 0);
                  }
                },
              ),
              ListTile(
                leading: Icon(
                  user == null ? Icons.login_rounded : Icons.logout_rounded,
                  color: user == null ? AppTheme.emeraldOk : AppTheme.crimsonErr,
                ),
                title: Text(user == null ? 'Iniciar Sesión / Registrarme' : 'Cerrar Sesión'),
                subtitle: Text(
                  user == null
                      ? 'Accede con Google, correo o crea tu cuenta'
                      : 'Salir de ${user.email}',
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleAuthAction();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificacionesBitacoraCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: _noLeidas > 0
              ? AppTheme.emeraldOk.withValues(alpha: 0.6)
              : AppTheme.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.notifications_active_outlined,
                size: 18,
                color: _noLeidas > 0 ? AppTheme.emeraldOk : AppTheme.goldLight,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'NOTIFICACIONES Y BITÁCORA',
                  style: TextStyle(
                    color: AppTheme.goldLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.9,
                  ),
                ),
              ),
              if (_noLeidas > 0)
                TextButton(
                  onPressed: _marcarNotificacionesLeidas,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  ),
                  child: Text('Marcar leídas ($_noLeidas)', style: const TextStyle(fontSize: 11.5)),
                )
              else
                TextButton(
                  onPressed: _abrirBandejaNotificaciones,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  ),
                  child: const Text('Ver todo', style: TextStyle(fontSize: 11.5)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_fidelidadNotificaciones.isEmpty && _fidelidadMovimientos.isEmpty)
            const Text(
              'Aquí verás los avisos cuando tu tarjeta de fidelidad sea canjeada por un tratamiento o beneficio.',
              style: TextStyle(color: AppTheme.mutedText, fontSize: 12.5, height: 1.35),
            )
          else ...[
            ..._fidelidadNotificaciones.take(3).map(
              (n) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: n.leida
                        ? AppTheme.borderSubtle
                        : AppTheme.emeraldOk.withValues(alpha: 0.55),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.card_giftcard_rounded,
                          size: 15,
                          color: n.leida ? AppTheme.goldLight : AppTheme.emeraldOk,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            n.titulo,
                            style: const TextStyle(
                              color: AppTheme.ivoryText,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (!n.leida)
                          const Text(
                            '● NUEVO',
                            style: TextStyle(
                              color: AppTheme.emeraldOk,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      n.mensaje,
                      style: const TextStyle(
                        color: AppTheme.goldLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (n.sedeNombre != null || n.createdAt != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        '${n.sedeNombre != null ? 'Sede ${n.sedeNombre} · ' : ''}${_formatFechaCorta(n.createdAt)}',
                        style: const TextStyle(color: AppTheme.mutedText, fontSize: 10.5),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_fidelidadMovimientos.isNotEmpty) ...[
              const SizedBox(height: 2),
              ..._fidelidadMovimientos.take(3).map(
                (m) => Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Row(
                    children: [
                      Icon(
                        m.cantidad > 0 ? Icons.verified_rounded : Icons.redeem_rounded,
                        size: 14,
                        color: m.cantidad > 0 ? AppTheme.goldPrimary : AppTheme.emeraldOk,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          '${m.cantidad > 0 ? '+${m.cantidad}' : '${m.cantidad}'} · ${m.nota ?? m.tipo}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildPerfilTab() {
    final user = AuthService.currentUser;
    final isGuest = user == null;
    final hoy = _hoyIso();

    final citasActivas = _misCitas.where((c) => c.estado != 'CANCELADA').toList();
    final totalInvertido = citasActivas.fold<double>(0, (sum, c) => sum + c.montoTotal);
    final citasHoyCount = citasActivas.where((c) => c.fechaCita == hoy).length;

    final confirmadas = citasActivas.where((c) => c.estado == 'CONFIRMADA' || c.estado == 'EN_PROCESO').toList();
    final pendientes = citasActivas.where((c) => c.estado == 'PENDIENTE_WHATSAPP' || c.estado == 'PENDIENTE').toList();
    final completadas = citasActivas.where((c) => c.estado == 'COMPLETADA').toList();

    final baseList = _perfilSoloHoy
        ? _misCitas.where((c) => c.fechaCita == hoy).toList()
        : _misCitas;

    final filtradas = switch (_perfilEstadoFiltro) {
      'CONFIRMADA' => baseList.where((c) => c.estado == 'CONFIRMADA' || c.estado == 'EN_PROCESO').toList(),
      'PENDIENTE' => baseList.where((c) => c.estado == 'PENDIENTE_WHATSAPP' || c.estado == 'PENDIENTE').toList(),
      'COMPLETADA' => baseList.where((c) => c.estado == 'COMPLETADA').toList(),
      _ => baseList,
    };

    final Cita? destacada = _perfilEstadoFiltro == 'TODAS'
        ? (confirmadas.isNotEmpty
            ? confirmadas.first
            : (pendientes.isNotEmpty ? pendientes.first : null))
        : null;

    final sedeLabel = user?.sedeNombre ?? _sedeSeleccionada?.nombre ?? 'Centro';

    return Stack(
      children: [
        RefreshIndicator(
          color: AppTheme.goldPrimary,
          onRefresh: _cargarMisCitas,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
            children: [
              // Card superior de bienvenida dinámico (exacto a la referencia)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppTheme.goldPrimary.withValues(alpha: 0.38),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            CcenteAvatar(
                              user: user,
                              radius: 24,
                              showEditBadge: !isGuest,
                              onTap: isGuest ? null : _abrirEditarPerfil,
                            ),
                            if (!isGuest)
                              Positioned(
                                left: 0,
                                bottom: 0,
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    color: AppTheme.emeraldOk,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppTheme.cardDark, width: 2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isGuest ? '¡Hola, Invitada!' : '¡Hola, ${user.primerNombre}!',
                                style: const TextStyle(
                                  color: AppTheme.ivoryText,
                                  fontSize: 18.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Row(
                                children: [
                                  const Icon(Icons.storefront_outlined,
                                      size: 13, color: AppTheme.goldPrimary),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      isGuest
                                          ? 'Sede $sedeLabel - Huancayo'
                                          : '${user.email} · Sede $sedeLabel',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppTheme.mutedText,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                          decoration: BoxDecoration(
                            color: isGuest
                                ? AppTheme.amberWarn.withValues(alpha: 0.16)
                                : AppTheme.emeraldBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: (isGuest ? AppTheme.amberWarn : AppTheme.emeraldOk)
                                  .withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            isGuest ? '● INVITADA' : '● CLIENTA VIP',
                            style: TextStyle(
                              color: isGuest ? AppTheme.amberWarn : AppTheme.emeraldOk,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _abrirBandejaNotificaciones,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceElevated,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _noLeidas > 0
                                        ? AppTheme.emeraldOk.withValues(alpha: 0.7)
                                        : AppTheme.borderSubtle,
                                  ),
                                ),
                                child: Icon(
                                  _noLeidas > 0
                                      ? Icons.notifications_active_rounded
                                      : Icons.notifications_none_rounded,
                                  size: 17,
                                  color: _noLeidas > 0 ? AppTheme.emeraldOk : AppTheme.ivoryText,
                                ),
                              ),
                              if (_noLeidas > 0)
                                Positioned(
                                  right: -3,
                                  top: -3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppTheme.crimsonErr,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      '$_noLeidas',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _PerfilMetricBox(
                          icon: Icons.calendar_today_outlined,
                          value: '${citasActivas.length}',
                          label: 'MIS CITAS',
                        ),
                        const SizedBox(width: 8),
                        _PerfilMetricBox(
                          icon: Icons.payments_outlined,
                          value: 'S/ ${totalInvertido.toStringAsFixed(0)}',
                          label: 'RESERVADO',
                        ),
                        const SizedBox(width: 8),
                        _PerfilMetricBox(
                          icon: Icons.star_border_rounded,
                          value: isGuest ? 'VIP' : '4.9',
                          label: 'MEMBRESÍA',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (!isGuest) ...[
                FidelidadReadonlyCard(
                  cuenta: _fidelidadCuenta,
                  sedeNombre: _sedeSeleccionada?.nombre,
                  loading: _loadingFidelidad,
                ),
                const SizedBox(height: 14),
                _buildNotificacionesBitacoraCard(),
                const SizedBox(height: 16),
              ],

              // Encabezado de filtros
              Row(
                children: [
                  const Text(
                    'MI AGENDA Y ACTIVIDAD',
                    style: TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: _cargarMisCitas,
                    child: const Row(
                      children: [
                        Icon(Icons.tune_rounded, size: 14, color: AppTheme.goldLight),
                        SizedBox(width: 4),
                        Text(
                          'Actualizar',
                          style: TextStyle(
                            color: AppTheme.goldLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Pills de fecha
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PerfilPill(
                      label: 'Todas las fechas (${_misCitas.length})',
                      selected: !_perfilSoloHoy,
                      onTap: () => setState(() => _perfilSoloHoy = false),
                    ),
                    const SizedBox(width: 8),
                    _PerfilPill(
                      label: 'Hoy ($citasHoyCount)',
                      selected: _perfilSoloHoy,
                      onTap: () => setState(() => _perfilSoloHoy = true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Pills de estado
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PerfilStatusChip(
                      label: 'Todas (${_misCitas.length})',
                      selected: _perfilEstadoFiltro == 'TODAS',
                      onTap: () => setState(() => _perfilEstadoFiltro = 'TODAS'),
                    ),
                    _PerfilStatusChip(
                      label: '● Confirmadas (${confirmadas.length})',
                      selected: _perfilEstadoFiltro == 'CONFIRMADA',
                      isGreen: true,
                      onTap: () => setState(() => _perfilEstadoFiltro = 'CONFIRMADA'),
                    ),
                    _PerfilStatusChip(
                      label: 'Pendientes (${pendientes.length})',
                      selected: _perfilEstadoFiltro == 'PENDIENTE',
                      onTap: () => setState(() => _perfilEstadoFiltro = 'PENDIENTE'),
                    ),
                    _PerfilStatusChip(
                      label: 'Completadas (${completadas.length})',
                      selected: _perfilEstadoFiltro == 'COMPLETADA',
                      onTap: () => setState(() => _perfilEstadoFiltro = 'COMPLETADA'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              if (isGuest) ...[
                // Tarjeta destacada invitada con estilo del dashboard
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.7)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 3.5, color: AppTheme.goldPrimary),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Text(
                                  '● MODO INVITADA ACTIVO',
                                  style: TextStyle(
                                    color: AppTheme.amberWarn,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Spacer(),
                                Text(
                                  'SIN REGISTRO',
                                  style: TextStyle(
                                    color: AppTheme.goldLight,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Activa tu Perfil Clienta VIP',
                              style: TextStyle(
                                color: AppTheme.ivoryText,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Inicia sesión o regístrate para visualizar tu historial, progreso de citas en tiempo real y beneficios exclusivos en Huancayo.',
                              style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
                            ),
                            const SizedBox(height: 12),
                            const DashedDivider(),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => setState(() => _tabIndex = 0),
                                    icon: const Icon(Icons.spa_outlined, size: 16),
                                    label: const Text('Ver Cartelera',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: _handleAuthAction,
                                    icon: const Icon(Icons.login_rounded, size: 17),
                                    label: const Text('Iniciar Sesión',
                                        style: TextStyle(fontSize: 12.5)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_loadingCitas) ...[
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary)),
                ),
              ] else if (filtradas.isEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.event_available_rounded,
                          size: 42, color: AppTheme.goldPrimary),
                      const SizedBox(height: 10),
                      const Text(
                        'Aún no tienes citas en esta vista.',
                        style: TextStyle(
                          color: AppTheme.ivoryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Reserva un tratamiento en Cartelera y aparecerá aquí al instante.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (_servicios.isNotEmpty) {
                            _irAReservar(_servicios.first);
                          } else {
                            setState(() => _tabIndex = 0);
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Reservar Mi Primera Cita'),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                if (destacada != null) ...[
                  _PerfilHighlightCitaCard(
                    cita: destacada,
                    userNombre: user.nombreCompleto,
                    formatAmPm: _formatAmPm,
                    onFicha: () => _verDetalleCita(destacada),
                    onWhatsApp: () => _enviarRecordatorioWhatsApp(destacada),
                  ),
                  const SizedBox(height: 12),
                ],
                ...filtradas
                    .where((c) => destacada == null || c.id != destacada.id)
                    .map((cita) {
                  final puedeCancelar = cita.estado == 'PENDIENTE_WHATSAPP' ||
                      cita.estado == 'PENDIENTE' ||
                      cita.estado == 'CONFIRMADA';
                  return _PerfilCitaRowCard(
                    cita: cita,
                    formatAmPm: _formatAmPm,
                    onWhatsApp: () => _enviarRecordatorioWhatsApp(cita),
                    onDetalle: () => _verDetalleCita(cita),
                    onCancelar: puedeCancelar ? () => _cancelarCita(cita) : null,
                  );
                }),
              ],

              const SizedBox(height: 14),

              // Bloque inferior de Datos de Cuenta y Sesión
              if (!isGuest)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardDark,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'DATOS DE MI CUENTA',
                        style: TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _PerfilDetalleRow('Nombre', user.nombreCompleto),
                      _PerfilDetalleRow('Correo', user.email),
                      _PerfilDetalleRow(
                        'Celular',
                        user.telefono.isEmpty ? 'No registrado' : user.telefono,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _abrirEditarPerfil,
                              icon: const Icon(Icons.edit_outlined, size: 17),
                              label: const Text('Editar perfil'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _handleAuthAction,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.crimsonErr,
                                side: BorderSide(
                                  color: AppTheme.crimsonErr.withValues(alpha: 0.45),
                                ),
                              ),
                              icon: const Icon(Icons.logout_rounded, size: 17),
                              label: const Text('Cerrar Sesión'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Botón flotante dorado "+ Gestionar" igual al de la imagen
        Positioned(
          right: 16,
          bottom: 16,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.goldPrimary.withValues(alpha: 0.32),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: FloatingActionButton.extended(
              heroTag: 'fab_perfil_gestionar',
              backgroundColor: AppTheme.goldPrimary,
              foregroundColor: AppTheme.bgCharcoal,
              onPressed: _abrirMenuGestionPerfil,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Gestionar',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PerfilMetricBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _PerfilMetricBox({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: AppTheme.goldLight),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: AppTheme.ivoryText,
                fontSize: 15.5,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.mutedText,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerfilPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PerfilPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.goldPrimary : AppTheme.cardDark,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppTheme.goldLight : AppTheme.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.bgCharcoal : AppTheme.ivoryText,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _PerfilStatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isGreen;
  final VoidCallback onTap;

  const _PerfilStatusChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isGreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? (isGreen ? AppTheme.emeraldBg : AppTheme.goldPrimary.withValues(alpha: 0.2))
                : AppTheme.cardDark,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? (isGreen ? AppTheme.emeraldOk : AppTheme.goldPrimary)
                  : AppTheme.borderSubtle,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? (isGreen ? AppTheme.emeraldOk : AppTheme.goldLight)
                  : AppTheme.mutedText,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _PerfilHighlightCitaCard extends StatelessWidget {
  final Cita cita;
  final String userNombre;
  final String Function(String) formatAmPm;
  final VoidCallback onFicha;
  final VoidCallback onWhatsApp;

  const _PerfilHighlightCitaCard({
    required this.cita,
    required this.userNombre,
    required this.formatAmPm,
    required this.onFicha,
    required this.onWhatsApp,
  });

  @override
  Widget build(BuildContext context) {
    final confirmada = cita.estado == 'CONFIRMADA' || cita.estado == 'EN_PROCESO';
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 3.5, color: AppTheme.goldPrimary),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      confirmada ? '● CITA CONFIRMADA' : '● PRÓXIMA EN AGENDA',
                      style: TextStyle(
                        color: confirmada ? AppTheme.emeraldOk : AppTheme.amberWarn,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${formatAmPm(cita.horaInicio)} - ${formatAmPm(cita.horaFin)}',
                      style: const TextStyle(
                        color: AppTheme.goldLight,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  cita.servicioNombre,
                                  style: const TextStyle(
                                    color: AppTheme.ivoryText,
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.goldPrimary.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text(
                                  'VIP',
                                  style: TextStyle(
                                    color: AppTheme.goldLight,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Sede ${cita.sedeNombre} · ${cita.estilistaNombre ?? 'Cualquiera disponible'}',
                            style: const TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'TOTAL',
                          style: TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'S/ ${cita.montoTotal.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: AppTheme.ivoryText,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        confirmada
                            ? 'Confirmada para ${cita.fechaCita}'
                            : 'Pendiente confirmación WhatsApp (${cita.fechaCita})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      confirmada ? '75%' : '35%',
                      style: const TextStyle(
                        color: AppTheme.goldLight,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: confirmada ? 0.75 : 0.35,
                    minHeight: 5,
                    backgroundColor: AppTheme.surfaceElevated,
                    valueColor: const AlwaysStoppedAnimation(AppTheme.goldPrimary),
                  ),
                ),
                const SizedBox(height: 12),
                const DashedDivider(),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onFicha,
                        icon: const Icon(Icons.description_outlined, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Ver Ficha', style: TextStyle(fontSize: 12.5)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: onWhatsApp,
                        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Recordatorio WhatsApp', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PerfilCitaRowCard extends StatelessWidget {
  final Cita cita;
  final String Function(String) formatAmPm;
  final VoidCallback onWhatsApp;
  final VoidCallback onDetalle;
  final VoidCallback? onCancelar;

  const _PerfilCitaRowCard({
    required this.cita,
    required this.formatAmPm,
    required this.onWhatsApp,
    required this.onDetalle,
    this.onCancelar,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = cita.estado == 'COMPLETADA';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: isDone ? AppTheme.emeraldBg : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  AppTheme.estadoLabel(cita.estado).toUpperCase(),
                  style: TextStyle(
                    color: isDone ? AppTheme.emeraldOk : AppTheme.goldLight,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${cita.fechaCita} · ${formatAmPm(cita.horaInicio)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.ivoryText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cita.servicioNombre,
                      style: const TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Sede ${cita.sedeNombre} · ${cita.estilistaNombre ?? 'Por asignar'}',
                      style: const TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('MONTO',
                      style: TextStyle(color: AppTheme.mutedText, fontSize: 9.5)),
                  Text(
                    'S/ ${cita.montoTotal.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppTheme.goldLight,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (cita.notasDiagnostico != null && cita.notasDiagnostico!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Nota: ${cita.notasDiagnostico}',
                style: const TextStyle(color: AppTheme.ivoryText, fontSize: 11.5),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const DashedDivider(),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: onWhatsApp,
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppTheme.emeraldBg,
                  foregroundColor: AppTheme.emeraldOk,
                  side: BorderSide(color: AppTheme.emeraldOk.withValues(alpha: 0.35)),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                label: const Text('Recordatorio WhatsApp', style: TextStyle(fontSize: 12)),
              ),
              OutlinedButton.icon(
                onPressed: onDetalle,
                icon: const Icon(Icons.description_outlined, size: 15),
                label: const Text('Ficha', style: TextStyle(fontSize: 12)),
              ),
              if (onCancelar != null)
                OutlinedButton(
                  onPressed: onCancelar,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.crimsonErr,
                    side: BorderSide(color: AppTheme.crimsonErr.withValues(alpha: 0.45)),
                  ),
                  child: const Text('Cancelar', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PerfilDetalleRow extends StatelessWidget {
  final String k;
  final String v;
  const _PerfilDetalleRow(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text('$k:', style: const TextStyle(color: AppTheme.mutedText, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(
                color: AppTheme.ivoryText,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
