import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/app_theme.dart';
import '../models/cita_model.dart';
import '../models/servicio_model.dart';
import '../models/usuario_model.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';
import '../services/citas_service.dart';
import '../widgets/ccente_brand.dart';
import '../widgets/cita_card.dart';
import 'editar_perfil_screen.dart';
import 'login_screen.dart';

class GestionCalendarioScreen extends StatefulWidget {
  const GestionCalendarioScreen({super.key});

  @override
  State<GestionCalendarioScreen> createState() => _GestionCalendarioScreenState();
}

class _GestionCalendarioScreenState extends State<GestionCalendarioScreen> {
  Future<void> _abrirEditarPerfil() async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EditarPerfilScreen()),
    );
    if (updated == true && mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const CcenteBrandEmblem(size: 34, borderRadius: 9),
            const SizedBox(width: 9),
            CcenteAvatar(
              user: user,
              radius: 17,
              showEditBadge: true,
              onTap: _abrirEditarPerfil,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Recepción & Agenda Global'),
                  if (user != null)
                    Text(
                      '${user.nombreCompleto} · ${user.rol}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.goldLight,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Editar perfil',
            onPressed: _abrirEditarPerfil,
            icon: const Icon(Icons.manage_accounts_outlined, color: AppTheme.goldLight),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () {
              AuthService.logout();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: const GestionCalendarioBody(),
    );
  }
}

class GestionCalendarioBody extends StatefulWidget {
  final VoidCallback? onAgendaChanged;

  const GestionCalendarioBody({super.key, this.onAgendaChanged});

  @override
  State<GestionCalendarioBody> createState() => _GestionCalendarioBodyState();
}

class _GestionCalendarioBodyState extends State<GestionCalendarioBody> {
  List<Sede> _sedes = [];
  List<Usuario> _estilistas = [];
  List<Servicio> _servicios = [];
  List<Cita> _citas = [];

  int? _sedeFiltro;
  String? _fechaFiltro;
  bool _soloSinAsignar = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fechaFiltro = _isoDate(DateTime.now());
    _loadInitial();
  }

  String _isoDate(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        CatalogoService.getSedes(),
        CatalogoService.getEstilistas(),
        CatalogoService.getServicios(),
      ]);
      if (!mounted) return;
      _sedes = results[0] as List<Sede>;
      _estilistas = results[1] as List<Usuario>;
      _servicios = results[2] as List<Servicio>;
      await _cargarCitas();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _cargarCitas() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final citas = await CitasService.getCitasGlobal(
        fecha: _fechaFiltro,
        sedeId: _sedeFiltro,
        sinAsignar: _soloSinAsignar,
      );
      if (!mounted) return;
      setState(() => _citas = citas);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _asignarEstilistaDialog(Cita cita) async {
    final candidatos = _estilistas
        .where((e) => e.sedeId == null || e.sedeId == cita.sedeId)
        .toList();

    final selected = await showModalBottomSheet<int?>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reasignar Estilista · ${cita.horaInicio} (${cita.sedeNombre})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.person_off_outlined, color: AppTheme.mutedText),
                title: const Text('Dejar sin asignar (Cualquiera disponible)'),
                onTap: () => Navigator.pop(ctx, -1),
              ),
              ...candidatos.map(
                (e) => ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.goldPrimary,
                    child: Icon(Icons.content_cut, color: AppTheme.bgCharcoal, size: 18),
                  ),
                  title: Text(e.nombreCompleto),
                  subtitle: Text(e.sedeNombre != null ? 'Sede ${e.sedeNombre}' : 'Multi-sede'),
                  trailing: cita.estilistaId == e.id
                      ? const Icon(Icons.check_circle, color: AppTheme.goldLight)
                      : null,
                  onTap: () => Navigator.pop(ctx, e.id),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (selected == null) return;
    try {
      await CitasService.asignarEstilista(cita.id, selected == -1 ? null : selected);
      await _cargarCitas();
      widget.onAgendaChanged?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estilista actualizada.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTheme.crimsonErr),
      );
    }
  }

  List<String> _siguientesEstados(String estadoActual) {
    switch (estadoActual.toUpperCase()) {
      case 'PENDIENTE_WHATSAPP':
      case 'PENDIENTE':
        return const ['CONFIRMADA', 'CANCELADA'];
      case 'CONFIRMADA':
        return const ['EN_PROCESO', 'COMPLETADA', 'CANCELADA'];
      case 'EN_PROCESO':
        return const ['COMPLETADA', 'CANCELADA'];
      case 'COMPLETADA':
      case 'CANCELADA':
      default:
        return const [];
    }
  }

  Future<void> _cambiarEstadoDialog(Cita cita) async {
    final estados = _siguientesEstados(cita.estado);
    if (estados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'La cita ya se encuentra en estado final (${AppTheme.estadoLabel(cita.estado)}).',
          ),
        ),
      );
      return;
    }

    final picked = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Siguiente Estado · Actual: ${AppTheme.estadoLabel(cita.estado)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...estados.map(
                (st) => ListTile(
                  leading: Icon(Icons.circle, color: AppTheme.estadoColor(st), size: 14),
                  title: Text(AppTheme.estadoLabel(st)),
                  onTap: () => Navigator.pop(ctx, st),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == cita.estado) return;

    try {
      await CitasService.actualizarEstado(cita.id, picked);
      await _cargarCitas();
      widget.onAgendaChanged?.call();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    }
  }

  Future<void> _copiarWhatsApp(Cita cita) async {
    final msg =
        'Hola ${cita.clienteNombre}, confirmamos tu reserva en CCente Salon Spa (Sede ${cita.sedeNombre}) '
        'para ${cita.servicioNombre} el ${cita.fechaCita} a las ${cita.horaInicio}.';
    await Clipboard.setData(ClipboardData(text: msg));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recordatorio WhatsApp copiado.')),
    );
  }

  Future<void> _abrirWalkInDialog() async {
    if (_sedes.isEmpty || _servicios.isEmpty) return;

    final created = await showDialog<bool>(
      context: context,
      builder: (_) => _WalkInCitaDialog(
        sedes: _sedes,
        servicios: _servicios,
        estilistas: _estilistas,
      ),
    );
    if (created == true) {
      await _cargarCitas();
      widget.onAgendaChanged?.call();
    }
  }

  Widget _buildCitaCard(Cita cita) {
    final esFinal = cita.estado == 'COMPLETADA' || cita.estado == 'CANCELADA';
    return CitaCard(
      cita: cita,
      showClientInfo: true,
      showEstilistaInfo: true,
      actions: [
        if (!esFinal)
          OutlinedButton.icon(
            onPressed: () => _asignarEstilistaDialog(cita),
            icon: const Icon(Icons.swap_horiz_rounded, size: 17),
            label: Text(cita.sinEstilista ? 'Asignar' : 'Reasignar'),
          ),
        OutlinedButton.icon(
          onPressed: () => _copiarWhatsApp(cita),
          icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
          label: const Text('WhatsApp'),
        ),
        if (!esFinal)
          ElevatedButton.icon(
            onPressed: () => _cambiarEstadoDialog(cita),
            icon: const Icon(Icons.sync_alt_rounded, size: 17),
            label: const Text('Estado'),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              color: AppTheme.bgCharcoal,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text(_fechaFiltro == null ? 'Todas las fechas' : _fechaFiltro!),
                      selected: _fechaFiltro != null,
                      selectedColor: AppTheme.goldPrimary,
                      labelStyle: TextStyle(
                        color: _fechaFiltro != null ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) {
                        setState(() {
                          _fechaFiltro =
                              _fechaFiltro != null ? null : _isoDate(DateTime.now());
                        });
                        _cargarCitas();
                      },
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Elegir fecha',
                      icon: const Icon(Icons.calendar_month_rounded, color: AppTheme.goldLight),
                      onPressed: () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: now,
                          firstDate: now.subtract(const Duration(days: 60)),
                          lastDate: now.add(const Duration(days: 90)),
                        );
                        if (picked != null) {
                          setState(() => _fechaFiltro = _isoDate(picked));
                          _cargarCitas();
                        }
                      },
                    ),
                    const SizedBox(width: 4),
                    ..._sedes.map((s) {
                      final sel = _sedeFiltro == s.id;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(s.nombre),
                          selected: sel,
                          selectedColor: AppTheme.goldPrimary,
                          labelStyle: TextStyle(
                            color: sel ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                            fontWeight: FontWeight.w700,
                          ),
                          onSelected: (_) {
                            setState(() => _sedeFiltro = sel ? null : s.id);
                            _cargarCitas();
                          },
                        ),
                      );
                    }),
                    FilterChip(
                      label: const Text('Sin estilista'),
                      selected: _soloSinAsignar,
                      selectedColor: AppTheme.amberWarn,
                      labelStyle: TextStyle(
                        color: _soloSinAsignar ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (v) {
                        setState(() => _soloSinAsignar = v);
                        _cargarCitas();
                      },
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary))
                  : _error != null
                      ? Center(child: Text(_error!))
                      : _citas.isEmpty
                          ? const Center(
                              child: Text(
                                'No hay citas registradas con estos filtros.',
                                style: TextStyle(color: AppTheme.mutedText),
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _cargarCitas,
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final cols = constraints.maxWidth >= 960 ? 2 : 1;
                                  if (cols == 1) {
                                    return ListView.builder(
                                      padding: const EdgeInsets.only(top: 8, bottom: 88),
                                      itemCount: _citas.length,
                                      itemBuilder: (context, idx) => _buildCitaCard(_citas[idx]),
                                    );
                                  }
                                  return GridView.builder(
                                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
                                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 2,
                                      mainAxisExtent: 265,
                                      crossAxisSpacing: 4,
                                      mainAxisSpacing: 4,
                                    ),
                                    itemCount: _citas.length,
                                    itemBuilder: (context, idx) => _buildCitaCard(_citas[idx]),
                                  );
                                },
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
            onPressed: _abrirWalkInDialog,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Cita Presencial'),
          ),
        ),
      ],
    );
  }
}

class _WalkInCitaDialog extends StatefulWidget {
  final List<Sede> sedes;
  final List<Servicio> servicios;
  final List<Usuario> estilistas;

  const _WalkInCitaDialog({
    required this.sedes,
    required this.servicios,
    required this.estilistas,
  });

  @override
  State<_WalkInCitaDialog> createState() => _WalkInCitaDialogState();
}

class _WalkInCitaDialogState extends State<_WalkInCitaDialog> {
  late int _sedeId;
  late int _servicioId;
  late List<Servicio> _serviciosSede;
  int? _estilistaId;
  DateTime _fecha = DateTime.now();
  List<HorarioSlot> _slots = [];
  String? _horaSeleccionada;
  bool _loadingSlots = false;
  bool _saving = false;

  final _nombreCtrl = TextEditingController();
  final _dniCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _notasCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sedeId = widget.sedes.first.id;
    _serviciosSede = widget.servicios;
    _servicioId = _serviciosSede.first.id;
    _loadServiciosYSlots();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _dniCtrl.dispose();
    _telefonoCtrl.dispose();
    _notasCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadServiciosYSlots() async {
    try {
      final list = await CatalogoService.getServicios(sedeId: _sedeId);
      if (mounted && list.isNotEmpty) {
        setState(() {
          _serviciosSede = list;
          if (!list.any((s) => s.id == _servicioId)) {
            _servicioId = list.first.id;
          }
        });
      }
    } catch (_) {}
    await _loadSlots();
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _loadSlots() async {
    setState(() {
      _loadingSlots = true;
      _horaSeleccionada = null;
    });
    try {
      final res = await CitasService.getDisponibilidad(
        sedeId: _sedeId,
        fecha: _isoDate(_fecha),
        servicioId: _servicioId,
        estilistaId: _estilistaId,
      );
      if (!mounted) return;
      final disponibles = res.slots.where((s) => s.disponible).toList();
      setState(() {
        _slots = disponibles;
        if (disponibles.isNotEmpty) {
          _horaSeleccionada = disponibles.first.horaInicio;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingSlots = false);
    }
  }

  Future<void> _guardar() async {
    if (_nombreCtrl.text.trim().isEmpty || _horaSeleccionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa el nombre del cliente y elige una hora disponible.')),
      );
      return;
    }
    if (!AuthService.isValidDni(_dniCtrl.text)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingresa un número de DNI válido (8 dígitos).')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await CitasService.crearCita(
        sedeId: _sedeId,
        servicioId: _servicioId,
        fecha: _isoDate(_fecha),
        horaInicio: _horaSeleccionada!,
        estilistaId: _estilistaId,
        origen: 'PRESENCIAL',
        estado: 'CONFIRMADA',
        clienteNombre: _nombreCtrl.text.trim(),
        clienteDni: _dniCtrl.text.trim(),
        clienteTelefono: _telefonoCtrl.text.trim(),
        notas: _notasCtrl.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
      _loadSlots();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estilistasSede = widget.estilistas
        .where((e) => e.sedeId == null || e.sedeId == _sedeId)
        .toList();

    return AlertDialog(
      title: const Text('Registrar Cita Presencial'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre del cliente *'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dniCtrl,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: const InputDecoration(
                labelText: 'Número de DNI * (8 dígitos)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _telefonoCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Teléfono / WhatsApp'),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _sedeId,
              decoration: const InputDecoration(labelText: 'Sede'),
              items: widget.sedes
                  .map((s) => DropdownMenuItem(value: s.id, child: Text('Sede ${s.nombre}')))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _sedeId = v;
                  _estilistaId = null;
                });
                _loadServiciosYSlots();
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _serviciosSede.any((s) => s.id == _servicioId)
                  ? _servicioId
                  : _serviciosSede.first.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Servicio Capilar'),
              items: _serviciosSede
                  .map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.nombre} (${s.duracionBaseMin} min · S/ ${s.precioBase.toStringAsFixed(0)})'),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() => _servicioId = v);
                _loadSlots();
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int?>(
              initialValue: _estilistaId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Estilista'),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Sin asignar / Cualquiera disponible'),
                ),
                ...estilistasSede.map((e) => DropdownMenuItem<int?>(
                      value: e.id,
                      child: Text(e.nombreCompleto),
                    )),
              ],
              onChanged: (v) {
                setState(() => _estilistaId = v);
                _loadSlots();
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text('Fecha: ${_isoDate(_fecha)}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton(
                  onPressed: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _fecha,
                      firstDate: DateTime(now.year, now.month, now.day),
                      lastDate: now.add(const Duration(days: 90)),
                    );
                    if (picked != null) {
                      setState(() => _fecha = picked);
                      _loadSlots();
                    }
                  },
                  child: const Text('Cambiar'),
                ),
              ],
            ),
            if (_loadingSlots)
              const LinearProgressIndicator(color: AppTheme.goldPrimary)
            else if (_slots.isEmpty)
              const Text(
                'Sin horarios libres para este filtro.',
                style: TextStyle(color: AppTheme.crimsonErr),
              )
            else
              DropdownButtonFormField<String>(
                initialValue: _horaSeleccionada,
                decoration: const InputDecoration(labelText: 'Hora disponible'),
                items: _slots
                    .map((s) => DropdownMenuItem(
                          value: s.horaInicio,
                          child: Text('${s.horaInicio} - ${s.horaFin}'),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _horaSeleccionada = v),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: _notasCtrl,
              decoration: const InputDecoration(labelText: 'Notas (opcional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        ElevatedButton(
          onPressed: _saving ? null : _guardar,
          child: _saving ? const Text('Guardando...') : const Text('Registrar'),
        ),
      ],
    );
  }
}
