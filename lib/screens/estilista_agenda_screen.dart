import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_theme.dart';
import '../models/cita_model.dart';
import '../services/auth_service.dart';
import '../services/citas_service.dart';
import '../widgets/ccente_brand.dart';
import 'editar_perfil_screen.dart';
import 'login_screen.dart';

class EstilistaAgendaScreen extends StatefulWidget {
  const EstilistaAgendaScreen({super.key});

  @override
  State<EstilistaAgendaScreen> createState() => _EstilistaAgendaScreenState();
}

class _EstilistaAgendaScreenState extends State<EstilistaAgendaScreen> {
  DateTime? _fechaFiltro = DateTime.now();
  String _estadoFiltro = 'TODAS';
  List<Cita> _citas = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarAgenda();
  }

  String _isoDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  String _formatAmPm(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final h24 = int.tryParse(parts[0]) ?? 9;
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    return '${h12.toString().padLeft(2, '0')}:${parts[1]} $suffix';
  }

  Future<void> _cargarAgenda() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await CitasService.getCitasEstilista(
        fecha: _fechaFiltro != null ? _isoDate(_fechaFiltro!) : null,
      );
      if (!mounted) return;
      setState(() => _citas = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cambiarEstado(Cita cita, String nuevoEstado) async {
    try {
      await CitasService.actualizarEstado(cita.id, nuevoEstado);
      await _cargarAgenda();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cita marcada como ${AppTheme.estadoLabel(nuevoEstado)}.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    }
  }

  void _verFichaTecnica(Cita cita) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ficha Técnica de Atención'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FichaRow('Clienta', cita.clienteNombre),
            _FichaRow('Teléfono', cita.clienteTelefono.isEmpty ? '-' : cita.clienteTelefono),
            _FichaRow('Tratamiento', cita.servicioNombre),
            _FichaRow('Sede', cita.sedeNombre),
            _FichaRow(
              'Horario',
              '${cita.fechaCita} · ${_formatAmPm(cita.horaInicio)} - ${_formatAmPm(cita.horaFin)}',
            ),
            _FichaRow('Monto', 'S/ ${cita.montoTotal.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            const Text(
              'Notas / Diagnóstico:',
              style: TextStyle(color: AppTheme.goldLight, fontWeight: FontWeight.w700, fontSize: 12.5),
            ),
            const SizedBox(height: 4),
            Text(
              cita.notasDiagnostico ?? 'Sin notas registradas.',
              style: const TextStyle(color: AppTheme.ivoryText, fontSize: 13),
            ),
          ],
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  Future<void> _recordatorioWhatsApp(Cita cita) async {
    final msg =
        'Hola ${cita.clienteNombre}, te recordamos tu cita en CCente Salon Spa (Sede ${cita.sedeNombre}) '
        'para ${cita.servicioNombre} el ${cita.fechaCita} a las ${_formatAmPm(cita.horaInicio)}. ¡Te esperamos!';
    await Clipboard.setData(ClipboardData(text: msg));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Mensaje de recordatorio WhatsApp copiado.')),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaFiltro ?? now,
      firstDate: now.subtract(const Duration(days: 60)),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _fechaFiltro = picked);
      _cargarAgenda();
    }
  }

  Future<void> _abrirEditarPerfil() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EditarPerfilScreen()),
    );
    if (updated == true && mounted) {
      setState(() {});
    }
  }

  void _abrirMenuPerfil() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cuenta de Estilista',
                style: TextStyle(
                  color: AppTheme.ivoryText,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.manage_accounts_rounded, color: AppTheme.goldLight),
                title: const Text('Editar Perfil'),
                subtitle: const Text('Actualizar foto, nombre y celular'),
                onTap: () {
                  Navigator.pop(ctx);
                  _abrirEditarPerfil();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout_rounded, color: AppTheme.crimsonErr),
                title: const Text('Cerrar Sesión'),
                onTap: () {
                  Navigator.pop(ctx);
                  _logout();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _logout() {
    AuthService.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final citasActivas = _citas.where((c) => c.estado != 'CANCELADA').toList();
    final generado = citasActivas.fold<double>(0, (acc, c) => acc + c.montoTotal);
    final enCursoList =
        citasActivas.where((c) => c.estado == 'CONFIRMADA' || c.estado == 'EN_PROCESO').toList();
    final pendientesList =
        citasActivas.where((c) => c.estado == 'PENDIENTE_WHATSAPP').toList();
    final completadasList = citasActivas.where((c) => c.estado == 'COMPLETADA').toList();

    final Cita? destacada =
        enCursoList.isNotEmpty ? enCursoList.first : (pendientesList.isNotEmpty ? pendientesList.first : null);

    final filtradas = switch (_estadoFiltro) {
      'EN_CURSO' =>
        _citas.where((c) => c.estado == 'CONFIRMADA' || c.estado == 'EN_PROCESO').toList(),
      'TODAS' => _citas,
      _ => _citas.where((c) => c.estado == _estadoFiltro).toList(),
    };

    final hoyIso = _isoDate(DateTime.now());
    final mananaDate = DateTime.now().add(const Duration(days: 1));
    final mananaIso = _isoDate(mananaDate);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                CcenteTopHeader(
                  sedeNombre: user?.sedeNombre ?? 'Centro',
                  onAvatarTap: _abrirMenuPerfil,
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppTheme.goldPrimary,
                    onRefresh: _cargarAgenda,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
                      children: [
                        // Card de bienvenida + 3 métricas
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.cardDark,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppTheme.goldPrimary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  CcenteAvatar(
                                    user: user,
                                    radius: 23,
                                    showEditBadge: true,
                                    onTap: _abrirEditarPerfil,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '¡Hola, ${user?.primerNombre ?? 'Estilista'}!',
                                          style: const TextStyle(
                                            color: AppTheme.ivoryText,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        Row(
                                          children: [
                                            const Icon(Icons.location_on_outlined,
                                                size: 13, color: AppTheme.goldPrimary),
                                            const SizedBox(width: 4),
                                            Flexible(
                                              child: Text(
                                                'Sede ${user?.sedeNombre ?? 'Centro'} - Huancayo',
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
                                  IconButton(
                                    tooltip: 'Editar perfil',
                                    onPressed: _abrirEditarPerfil,
                                    icon: const Icon(Icons.edit_outlined,
                                        color: AppTheme.goldLight, size: 20),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: AppTheme.emeraldBg,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: AppTheme.emeraldOk.withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: const Text(
                                      '● EN SERVICIO',
                                      style: TextStyle(
                                        color: AppTheme.emeraldOk,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  _MetricBox(
                                    icon: Icons.calendar_today_outlined,
                                    value: '${citasActivas.length}',
                                    label: 'CITAS HOY',
                                  ),
                                  const SizedBox(width: 8),
                                  _MetricBox(
                                    icon: Icons.payments_outlined,
                                    value: 'S/ ${generado.toStringAsFixed(0)}',
                                    label: 'GENERADO',
                                  ),
                                  const SizedBox(width: 8),
                                  const _MetricBox(
                                    icon: Icons.star_border_rounded,
                                    value: '4.9',
                                    label: 'VALORACIÓN',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // FECHA DE AGENDA + Semana
                        Row(
                          children: [
                            const Text(
                              'FECHA DE AGENDA',
                              style: TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: _pickDate,
                              child: const Row(
                                children: [
                                  Icon(Icons.tune_rounded, size: 14, color: AppTheme.goldLight),
                                  SizedBox(width: 4),
                                  Text(
                                    'Calendario',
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

                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _DateFilterPill(
                                label: 'Hoy (${citasActivas.length})',
                                selected: _fechaFiltro != null && _isoDate(_fechaFiltro!) == hoyIso,
                                onTap: () {
                                  setState(() => _fechaFiltro = DateTime.now());
                                  _cargarAgenda();
                                },
                              ),
                              const SizedBox(width: 8),
                              _DateFilterPill(
                                label: 'Mañana',
                                selected:
                                    _fechaFiltro != null && _isoDate(_fechaFiltro!) == mananaIso,
                                onTap: () {
                                  setState(() => _fechaFiltro = mananaDate);
                                  _cargarAgenda();
                                },
                              ),
                              const SizedBox(width: 8),
                              _DateFilterPill(
                                label: 'Todas las fechas',
                                selected: _fechaFiltro == null,
                                onTap: () {
                                  setState(() => _fechaFiltro = null);
                                  _cargarAgenda();
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Filtros por estado
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _StatusChip(
                                label: 'Todas (${_citas.length})',
                                selected: _estadoFiltro == 'TODAS',
                                onTap: () => setState(() => _estadoFiltro = 'TODAS'),
                              ),
                              _StatusChip(
                                label: '● En Curso (${enCursoList.length})',
                                selected: _estadoFiltro == 'EN_CURSO',
                                isGreen: true,
                                onTap: () => setState(() => _estadoFiltro = 'EN_CURSO'),
                              ),
                              _StatusChip(
                                label: 'Pendientes (${pendientesList.length})',
                                selected: _estadoFiltro == 'PENDIENTE_WHATSAPP',
                                onTap: () => setState(() => _estadoFiltro = 'PENDIENTE_WHATSAPP'),
                              ),
                              _StatusChip(
                                label: 'Finalizadas (${completadasList.length})',
                                selected: _estadoFiltro == 'COMPLETADA',
                                onTap: () => setState(() => _estadoFiltro = 'COMPLETADA'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: CircularProgressIndicator(color: AppTheme.goldPrimary),
                            ),
                          )
                        else if (_error != null)
                          Center(child: Text(_error!))
                        else if (filtradas.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(32),
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: const Column(
                              children: [
                                Icon(Icons.event_available_rounded,
                                    size: 42, color: AppTheme.goldPrimary),
                                SizedBox(height: 10),
                                Text(
                                  'Sin citas para este filtro.',
                                  style: TextStyle(color: AppTheme.mutedText),
                                ),
                              ],
                            ),
                          )
                        else ...[
                          if (destacada != null && _estadoFiltro == 'TODAS') ...[
                            _ActiveCitaHighlightCard(
                              cita: destacada,
                              formatAmPm: _formatAmPm,
                              onFicha: () => _verFichaTecnica(destacada),
                              onIniciar: destacada.estado == 'CONFIRMADA'
                                  ? () => _cambiarEstado(destacada, 'EN_PROCESO')
                                  : null,
                              onFinalizar: destacada.estado == 'EN_PROCESO' ||
                                      destacada.estado == 'CONFIRMADA'
                                  ? () => _cambiarEstado(destacada, 'COMPLETADA')
                                  : null,
                            ),
                            const SizedBox(height: 12),
                          ],
                          ...filtradas
                              .where((c) => !(_estadoFiltro == 'TODAS' && destacada?.id == c.id))
                              .map((cita) => _AgendaItemCard(
                                    cita: cita,
                                    formatAmPm: _formatAmPm,
                                    onWhatsApp: () => _recordatorioWhatsApp(cita),
                                    onFicha: () => _verFichaTecnica(cita),
                                    onConfirmar: cita.estado == 'PENDIENTE_WHATSAPP'
                                        ? () => _cambiarEstado(cita, 'CONFIRMADA')
                                        : null,
                                    onIniciar: cita.estado == 'CONFIRMADA'
                                        ? () => _cambiarEstado(cita, 'EN_PROCESO')
                                        : null,
                                    onCompletar: cita.estado == 'EN_PROCESO' ||
                                            cita.estado == 'CONFIRMADA'
                                        ? () => _cambiarEstado(cita, 'COMPLETADA')
                                        : null,
                                  )),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.extended(
                backgroundColor: AppTheme.goldPrimary,
                foregroundColor: AppTheme.bgCharcoal,
                onPressed: _cargarAgenda,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Actualizar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveCitaHighlightCard extends StatelessWidget {
  final Cita cita;
  final String Function(String) formatAmPm;
  final VoidCallback onFicha;
  final VoidCallback? onIniciar;
  final VoidCallback? onFinalizar;

  const _ActiveCitaHighlightCard({
    required this.cita,
    required this.formatAmPm,
    required this.onFicha,
    this.onIniciar,
    this.onFinalizar,
  });

  @override
  Widget build(BuildContext context) {
    final enProceso = cita.estado == 'EN_PROCESO';
    final confirmada = cita.estado == 'CONFIRMADA';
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
                      enProceso
                          ? '● EN ATENCIÓN AHORA'
                          : (confirmada ? '● CITA CONFIRMADA' : '● PRÓXIMA EN TURNO'),
                      style: TextStyle(
                        color: enProceso ? AppTheme.skyInfo : AppTheme.emeraldOk,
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
                                  cita.clienteNombre,
                                  style: const TextStyle(
                                    color: AppTheme.ivoryText,
                                    fontSize: 18,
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
                            cita.servicioNombre,
                            style: const TextStyle(color: AppTheme.mutedText, fontSize: 13),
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
                    Text(
                      enProceso
                          ? 'Atención en progreso (${cita.duracionCalculadaMin} min)'
                          : (confirmada
                              ? 'Lista para iniciar atención (${cita.duracionCalculadaMin} min)'
                              : 'Pendiente confirmación WhatsApp'),
                      style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                    ),
                    const Spacer(),
                    Text(
                      enProceso ? '75%' : (confirmada ? '45%' : '20%'),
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
                    value: enProceso ? 0.75 : (confirmada ? 0.45 : 0.20),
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
                        label: const Text('Ficha Técnica', style: TextStyle(fontSize: 12.5)),
                      ),
                    ),
                    if (onIniciar != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onIniciar,
                          icon: const Icon(Icons.play_arrow_rounded, size: 17),
                          label: const Text('Iniciar', style: TextStyle(fontSize: 12.5)),
                        ),
                      ),
                    ] else if (onFinalizar != null) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onFinalizar,
                          icon: const Icon(Icons.check_circle_outline_rounded, size: 17),
                          label: const Text('Finalizar', style: TextStyle(fontSize: 12.5)),
                        ),
                      ),
                    ],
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

class _AgendaItemCard extends StatelessWidget {
  final Cita cita;
  final String Function(String) formatAmPm;
  final VoidCallback onWhatsApp;
  final VoidCallback onFicha;
  final VoidCallback? onConfirmar;
  final VoidCallback? onIniciar;
  final VoidCallback? onCompletar;

  const _AgendaItemCard({
    required this.cita,
    required this.formatAmPm,
    required this.onWhatsApp,
    required this.onFicha,
    this.onConfirmar,
    this.onIniciar,
    this.onCompletar,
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
                  color: isDone
                      ? AppTheme.emeraldBg
                      : AppTheme.surfaceElevated,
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
              const Spacer(),
              Text(
                '${formatAmPm(cita.horaInicio)} - ${formatAmPm(cita.horaFin)}',
                style: const TextStyle(
                  color: AppTheme.ivoryText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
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
                      cita.clienteNombre,
                      style: const TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cita.servicioNombre,
                      style: const TextStyle(color: AppTheme.mutedText, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'MONTO',
                    style: TextStyle(color: AppTheme.mutedText, fontSize: 9.5),
                  ),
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
                onPressed: onFicha,
                icon: const Icon(Icons.description_outlined, size: 15),
                label: const Text('Ficha', style: TextStyle(fontSize: 12)),
              ),
              if (onConfirmar != null)
                ElevatedButton(
                  onPressed: onConfirmar,
                  child: const Text('Confirmar', style: TextStyle(fontSize: 12)),
                ),
              if (onIniciar != null)
                ElevatedButton(
                  onPressed: onIniciar,
                  child: const Text('Iniciar', style: TextStyle(fontSize: 12)),
                ),
              if (onCompletar != null)
                ElevatedButton(
                  onPressed: onCompletar,
                  child: const Text('Finalizar', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _MetricBox({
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

class _DateFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DateFilterPill({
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

class _StatusChip extends StatelessWidget {
  final String label;
  final bool selected;
  final bool isGreen;
  final VoidCallback onTap;

  const _StatusChip({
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

class _FichaRow extends StatelessWidget {
  final String k;
  final String v;
  const _FichaRow(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text('$k:', style: const TextStyle(color: AppTheme.mutedText, fontSize: 13)),
          ),
          Expanded(
            child: Text(
              v,
              style: const TextStyle(color: AppTheme.ivoryText, fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
