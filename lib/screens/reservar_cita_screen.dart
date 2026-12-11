import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/cita_model.dart';
import '../models/servicio_model.dart';
import '../models/usuario_model.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';
import '../services/citas_service.dart';
import '../widgets/auth_gate_modal.dart';
import '../widgets/ccente_brand.dart';
import '../widgets/responsive_layout.dart';

class ReservarCitaScreen extends StatefulWidget {
  final Servicio servicio;
  final List<Servicio> serviciosDisponibles;
  final List<Sede> sedes;
  final Sede? sedeInicial;
  final Promocion? promocion;
  final bool permitirCambiarServicio;

  const ReservarCitaScreen({
    super.key,
    required this.servicio,
    this.serviciosDisponibles = const [],
    required this.sedes,
    this.sedeInicial,
    this.promocion,
    this.permitirCambiarServicio = false,
  });

  @override
  State<ReservarCitaScreen> createState() => _ReservarCitaScreenState();
}

class _ReservarCitaScreenState extends State<ReservarCitaScreen> {
  late Sede _sedeSeleccionada;
  late Servicio _servicioSeleccionado;
  List<Servicio> _serviciosSede = [];
  DateTime _fechaSeleccionada = DateTime.now();
  List<Usuario> _estilistas = [];
  int? _estilistaId; // null = Cualquiera disponible

  List<HorarioSlot> _slots = [];
  HorarioSlot? _slotSeleccionado;
  bool _loadingEstilistas = false;
  bool _loadingSlots = false;
  bool _submitting = false;
  String? _slotsError;

  final _notasCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _sedeSeleccionada = widget.sedeInicial ??
        (widget.sedes.isNotEmpty
            ? widget.sedes.first
            : const Sede(id: 1, nombre: 'Centro'));
    _servicioSeleccionado = widget.servicio;
    _serviciosSede = widget.serviciosDisponibles.isNotEmpty
        ? widget.serviciosDisponibles
        : [widget.servicio];
    _cargarSedeDatos();
  }

  @override
  void dispose() {
    _notasCtrl.dispose();
    super.dispose();
  }

  String _formatDateIso(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  String _weekdayUpper(DateTime d) {
    const days = ['LUN', 'MAR', 'MIÉ', 'JUE', 'VIE', 'SÁB', 'DOM'];
    return days[d.weekday - 1];
  }

  String _monthYearLabel(DateTime d) {
    const months = [
      'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return '${months[d.month - 1]} ${d.year}';
  }

  String _formatDuration(int min) {
    final h = min ~/ 60;
    final m = min % 60;
    if (h > 0 && m > 0) return '${h}h ${m}m aprox.';
    if (h > 0) return '${h}h aprox.';
    return '${m}m aprox.';
  }

  String _formatAmPm(String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length != 2) return hhmm;
    final h24 = int.tryParse(parts[0]) ?? 9;
    final m = parts[1];
    final suffix = h24 >= 12 ? 'PM' : 'AM';
    final h12 = h24 == 0 ? 12 : (h24 > 12 ? h24 - 12 : h24);
    return '${h12.toString().padLeft(2, '0')}:$m $suffix';
  }

  bool get _promoAplicaAServicio =>
      widget.promocion != null &&
      (widget.promocion!.servicioId == null ||
          widget.promocion!.servicioId == _servicioSeleccionado.id);

  double get _precioFinal => _promoAplicaAServicio
      ? widget.promocion!.precioOferta
      : _servicioSeleccionado.precioBase;

  int get _pasoActual => _slotSeleccionado != null ? 4 : 3;

  Future<void> _cargarSedeDatos() async {
    await Future.wait([
      _cargarServiciosSede(),
      _cargarEstilistas(),
    ]);
    await _cargarDisponibilidad();
  }

  Future<void> _cargarServiciosSede() async {
    try {
      final list = await CatalogoService.getServicios(sedeId: _sedeSeleccionada.id);
      if (!mounted || list.isEmpty) return;
      setState(() {
        _serviciosSede = list;
        final match = list.where((s) => s.id == _servicioSeleccionado.id).toList();
        if (match.isNotEmpty) {
          _servicioSeleccionado = match.first;
        } else if (widget.permitirCambiarServicio) {
          _servicioSeleccionado = list.first;
        }
      });
    } catch (_) {}
  }

  Future<void> _cargarEstilistas() async {
    setState(() => _loadingEstilistas = true);
    try {
      final list = await CatalogoService.getEstilistas(sedeId: _sedeSeleccionada.id);
      if (!mounted) return;
      setState(() {
        _estilistas = list;
        if (_estilistaId != null && !list.any((e) => e.id == _estilistaId)) {
          _estilistaId = null;
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loadingEstilistas = false);
    }
  }

  Future<void> _cargarDisponibilidad() async {
    setState(() {
      _loadingSlots = true;
      _slotsError = null;
      _slotSeleccionado = null;
    });
    try {
      final res = await CitasService.getDisponibilidad(
        sedeId: _sedeSeleccionada.id,
        fecha: _formatDateIso(_fechaSeleccionada),
        servicioId: _servicioSeleccionado.id,
        estilistaId: _estilistaId,
      );
      if (!mounted) return;
      setState(() {
        _slots = res.slots;
        if (res.estilistasSede.isNotEmpty) {
          _estilistas = res.estilistasSede;
          if (_estilistaId != null &&
              !_estilistas.any((e) => e.id == _estilistaId)) {
            _estilistaId = null;
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _slotsError = e.toString());
    } finally {
      if (mounted) setState(() => _loadingSlots = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _fechaSeleccionada = picked);
      _cargarDisponibilidad();
    }
  }

  Future<void> _confirmarReserva() async {
    if (_slotSeleccionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un horario disponible.')),
      );
      return;
    }

    if (AuthService.isGuest) {
      final authenticated = await ensureAuthenticated(
        context,
        actionTitle: 'Confirma tu identidad para agendar',
        actionSummary:
            '${_servicioSeleccionado.nombre} · Sede ${_sedeSeleccionada.nombre}\n'
            '${_formatDateIso(_fechaSeleccionada)} · ${_formatAmPm(_slotSeleccionado!.horaInicio)} · S/ ${_precioFinal.toStringAsFixed(0)}',
        preferredSedeId: _sedeSeleccionada.id,
      );
      if (!authenticated || !mounted) return;
    }

    setState(() => _submitting = true);
    try {
      final cita = await CitasService.crearCita(
        sedeId: _sedeSeleccionada.id,
        servicioId: _servicioSeleccionado.id,
        fecha: _formatDateIso(_fechaSeleccionada),
        horaInicio: _slotSeleccionado!.horaInicio,
        estilistaId: _estilistaId,
        promocionId: _promoAplicaAServicio ? widget.promocion?.id : null,
        notas: _notasCtrl.text,
      );

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppTheme.emeraldOk, size: 28),
              SizedBox(width: 10),
              Expanded(child: Text('¡Reserva Registrada!')),
            ],
          ),
          content: Text(
            'Tu cita para "${cita.servicioNombre}" en Sede ${cita.sedeNombre} '
            'el ${cita.fechaCita} de ${cita.horaInicio} a ${cita.horaFin} '
            'se registró con estado ${AppTheme.estadoLabel(cita.estado)}.',
            style: const TextStyle(color: AppTheme.ivoryText),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Ver Mi Agenda'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: e.statusCode == 409 ? AppTheme.amberWarn : AppTheme.crimsonErr,
        ),
      );
      if (e.statusCode == 409) {
        _cargarDisponibilidad();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final quickDates = List.generate(
      14,
      (i) => DateTime(today.year, today.month, today.day).add(Duration(days: i)),
    );

    final mananaSlots = _slots.where((s) => s.esManana).toList();
    final tardeSlots = _slots.where((s) => !s.esManana).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            CcenteTopHeader(
              sedeNombre: _sedeSeleccionada.nombre,
              sedes: widget.sedes,
              onSelectSede: (sede) {
                setState(() => _sedeSeleccionada = sede);
                _cargarSedeDatos();
              },
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: ResponsiveContentFrame(
                  maxWidth: 880,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // RESERVA EN LÍNEA · Flujo secuencial + barra
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.of(context).pop(),
                            child: const Icon(Icons.arrow_back_ios_new_rounded,
                                size: 16, color: AppTheme.goldLight),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.calendar_today_rounded,
                              size: 14, color: AppTheme.goldPrimary),
                          const SizedBox(width: 6),
                          const Expanded(
                            child: Text(
                              'RESERVA EN LÍNEA',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppTheme.ivoryText,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '● Paso $_pasoActual de 4',
                            style: const TextStyle(
                              color: AppTheme.goldLight,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: _pasoActual / 4,
                          minHeight: 3,
                          backgroundColor: AppTheme.surfaceElevated,
                          valueColor: const AlwaysStoppedAnimation(AppTheme.goldPrimary),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Card resumen + selector secuencial de Sede y Servicio
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppTheme.goldPrimary.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (ApiConfig.resolveMediaUrl(_servicioSeleccionado.imagenUrl) != null) ...[
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      ApiConfig.resolveMediaUrl(_servicioSeleccionado.imagenUrl)!,
                                      width: 62,
                                      height: 62,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 9, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppTheme.goldPrimary.withValues(alpha: 0.16),
                                              borderRadius: BorderRadius.circular(10),
                                              border: Border.all(
                                                color: AppTheme.goldPrimary.withValues(alpha: 0.45),
                                              ),
                                            ),
                                            child: Text(
                                              _promoAplicaAServicio
                                                  ? 'PROMO APLICADA'
                                                  : '${_servicioSeleccionado.categoria.toUpperCase()} PREMIUM',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppTheme.goldLight,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                          const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.verified_outlined,
                                                  size: 13, color: AppTheme.mutedText),
                                              SizedBox(width: 3),
                                              Text(
                                                'Garantizado',
                                                style: TextStyle(
                                                  color: AppTheme.mutedText,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _servicioSeleccionado.nombre,
                                        style: const TextStyle(
                                          color: AppTheme.ivoryText,
                                          fontSize: 17.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.location_on_outlined,
                                              size: 14, color: AppTheme.goldPrimary),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'Sede ${_sedeSeleccionada.nombre} · ${_sedeSeleccionada.direccion ?? 'Huancayo'}',
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppTheme.mutedText,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'MONTO TOTAL',
                                      style: TextStyle(
                                        color: AppTheme.mutedText,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    Text(
                                      'S/ ${_precioFinal.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: AppTheme.goldLight,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            if (_serviciosSede.length > 1 && widget.permitirCambiarServicio) ...[
                              const SizedBox(height: 12),
                              DropdownButtonFormField<int>(
                                initialValue: _serviciosSede.any((s) => s.id == _servicioSeleccionado.id)
                                    ? _servicioSeleccionado.id
                                    : _serviciosSede.first.id,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Paso 1 · Servicio Capilar en esta sede',
                                  prefixIcon: Icon(Icons.content_cut_rounded),
                                ),
                                items: _serviciosSede
                                    .map((s) => DropdownMenuItem(
                                          value: s.id,
                                          child: Text(
                                            '${s.nombre} · ${s.duracionBaseMin} min · S/ ${s.precioBase.toStringAsFixed(0)}',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ))
                                    .toList(),
                                onChanged: (id) {
                                  if (id == null) return;
                                  final picked = _serviciosSede.firstWhere((s) => s.id == id);
                                  setState(() => _servicioSeleccionado = picked);
                                  _cargarDisponibilidad();
                                },
                              ),
                            ],
                            const Divider(height: 20),
                            Wrap(
                              spacing: 14,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.schedule_rounded,
                                        size: 14, color: AppTheme.goldPrimary),
                                    const SizedBox(width: 5),
                                    Text(
                                      _formatDuration(_servicioSeleccionado.duracionBaseMin),
                                      style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
                                    ),
                                  ],
                                ),
                                const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.eco_outlined,
                                        size: 14, color: AppTheme.goldPrimary),
                                    SizedBox(width: 5),
                                    Text(
                                      'Libre de formol',
                                      style: TextStyle(color: AppTheme.mutedText, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),

                    // 1. Selecciona la Fecha
                    Row(
                      children: [
                        const _StepBadge('1'),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Selecciona la Fecha',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.ivoryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: _pickDate,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _monthYearLabel(_fechaSeleccionada),
                                style: const TextStyle(
                                  color: AppTheme.goldLight,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded,
                                  size: 17, color: AppTheme.goldLight),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: quickDates.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, idx) {
                          final date = quickDates[idx];
                          final isToday = idx == 0;
                          final selected =
                              _formatDateIso(date) == _formatDateIso(_fechaSeleccionada);
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              setState(() => _fechaSeleccionada = date);
                              _cargarDisponibilidad();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 56,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              decoration: BoxDecoration(
                                color: selected ? AppTheme.goldPrimary : AppTheme.cardDark,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: selected ? AppTheme.goldLight : AppTheme.borderSubtle,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _weekdayUpper(date),
                                    style: TextStyle(
                                      color: selected ? AppTheme.bgCharcoal : AppTheme.mutedText,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${date.day}',
                                    style: TextStyle(
                                      color: selected ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  if (isToday)
                                    Text(
                                      '● HOY',
                                      style: TextStyle(
                                        color: selected ? AppTheme.bgCharcoal : AppTheme.goldLight,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    )
                                  else
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: idx % 3 == 0
                                            ? AppTheme.mutedText
                                            : AppTheme.goldPrimary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 7, color: AppTheme.goldPrimary),
                            SizedBox(width: 5),
                            Text('Alta disponibilidad',
                                style: TextStyle(color: AppTheme.mutedText, fontSize: 11)),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.circle, size: 7, color: AppTheme.mutedText),
                            SizedBox(width: 5),
                            Text('Cupos limitados',
                                style: TextStyle(color: AppTheme.mutedText, fontSize: 11)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 2. Elige tu Especialista
                    Row(
                      children: [
                        const _StepBadge('2'),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Elige tu Especialista',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.ivoryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _estilistas.isEmpty
                              ? 'OPCIONAL'
                              : '${_estilistas.length} registrada${_estilistas.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_loadingEstilistas)
                      const LinearProgressIndicator(color: AppTheme.goldPrimary)
                    else
                      SizedBox(
                        height: 102,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                setState(() => _estilistaId = null);
                                _cargarDisponibilidad();
                              },
                              child: Container(
                                width: 232,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppTheme.cardDark,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _estilistaId == null
                                        ? AppTheme.goldPrimary
                                        : AppTheme.borderSubtle,
                                    width: _estilistaId == null ? 1.4 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const CircleAvatar(
                                      radius: 21,
                                      backgroundColor: AppTheme.goldPrimary,
                                      child: Icon(Icons.bolt_rounded,
                                          color: AppTheme.bgCharcoal, size: 21),
                                    ),
                                    const SizedBox(width: 10),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'Cualquiera disponible',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: AppTheme.ivoryText,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          SizedBox(height: 2),
                                          Text(
                                            'Asignación más rápida',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: AppTheme.goldLight,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          SizedBox(height: 1),
                                          Text(
                                            'Sin tiempo de espera extra',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: AppTheme.mutedText,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_estilistaId == null) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.check_circle_outline_rounded,
                                          color: AppTheme.goldLight, size: 18),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            ..._estilistas.map((est) {
                              final selected = _estilistaId == est.id;
                              final freeSlotsCount = _slots
                                  .where((s) => s.estilistasDisponiblesIds.contains(est.id))
                                  .length;
                              final availableAtSelected = _slotSeleccionado == null
                                  ? freeSlotsCount > 0
                                  : _slotSeleccionado!.estilistasDisponiblesIds.contains(est.id);
                              final statusText = _loadingSlots
                                  ? 'Consultando horario...'
                                  : _slotSeleccionado != null
                                      ? (availableAtSelected
                                          ? 'Disponible · ${_formatAmPm(_slotSeleccionado!.horaInicio)}'
                                          : 'Ocupada en este horario')
                                      : (freeSlotsCount > 0
                                          ? '$freeSlotsCount horarios libres'
                                          : 'Sin horarios libres');
                              final statusColor = _loadingSlots
                                  ? AppTheme.mutedText
                                  : availableAtSelected
                                      ? AppTheme.emeraldOk
                                      : AppTheme.amberWarn;

                              return Padding(
                                padding: const EdgeInsets.only(left: 10),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    setState(() => _estilistaId = est.id);
                                    _cargarDisponibilidad();
                                  },
                                  child: Container(
                                    width: 212,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: AppTheme.cardDark,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: selected
                                            ? AppTheme.goldPrimary
                                            : AppTheme.borderSubtle,
                                        width: selected ? 1.4 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CcenteAvatar(user: est, radius: 20),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                est.nombreCompleto,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: AppTheme.ivoryText,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                statusText,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: statusColor,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 1),
                                              Row(
                                                children: [
                                                  const Icon(Icons.star_rounded,
                                                      size: 12, color: AppTheme.goldPrimary),
                                                  const SizedBox(width: 3),
                                                  Expanded(
                                                    child: Text(
                                                      '4.9${est.sedeNombre != null ? ' · Sede ${est.sedeNombre}' : ''}',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: AppTheme.goldLight,
                                                        fontSize: 10.5,
                                                        fontWeight: FontWeight.w600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (selected) ...[
                                          const SizedBox(width: 4),
                                          const Icon(Icons.check_circle_outline_rounded,
                                              color: AppTheme.goldLight, size: 17),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    const SizedBox(height: 22),

                    // 3. Horario Disponible
                    const Row(
                      children: [
                        _StepBadge('3'),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Horario Disponible',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppTheme.ivoryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Perú (GMT-5)',
                          style: TextStyle(color: AppTheme.mutedText, fontSize: 10.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_loadingSlots)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(color: AppTheme.goldPrimary),
                        ),
                      )
                    else if (_slotsError != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.crimsonErr.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _slotsError!,
                          style: const TextStyle(color: AppTheme.crimsonErr),
                        ),
                      )
                    else ...[
                      _SlotGridSection(
                        icon: Icons.wb_twilight_rounded,
                        title: 'TURNO MAÑANA',
                        slots: mananaSlots,
                        selectedSlot: _slotSeleccionado,
                        formatTime: _formatAmPm,
                        onSelect: (s) => setState(() => _slotSeleccionado = s),
                      ),
                      const SizedBox(height: 16),
                      _SlotGridSection(
                        icon: Icons.wb_sunny_outlined,
                        title: 'TURNO TARDE',
                        slots: tardeSlots,
                        selectedSlot: _slotSeleccionado,
                        formatTime: _formatAmPm,
                        onSelect: (s) => setState(() => _slotSeleccionado = s),
                      ),
                      if (_slotSeleccionado != null) ...[
                        const SizedBox(height: 16),
                        _EstilistasEnHorarioCard(
                          horaLabel: _formatAmPm(_slotSeleccionado!.horaInicio),
                          estilistas: _estilistas
                              .where((e) => _slotSeleccionado!.estilistasDisponiblesIds.contains(e.id))
                              .toList(),
                          selectedEstilistaId: _estilistaId,
                          onSelectEstilista: (id) {
                            setState(() => _estilistaId = id);
                          },
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),

                    // Notas o condiciones especiales
                    const Row(
                      children: [
                        Icon(Icons.edit_note_rounded, size: 17, color: AppTheme.goldLight),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Notas o condiciones especiales de tu cabello',
                            style: TextStyle(
                              color: AppTheme.ivoryText,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _notasCtrl,
                      maxLines: 3,
                      maxLength: 140,
                      decoration: const InputDecoration(
                        hintText:
                            'Ej. Tengo decoloración previa o mechas balayage, cuero cabelludo sensible...',
                      ),
                    ),
                  ],
                ),
                ),
              ),
            ),

            // Barra inferior sticky RESUMEN DE PAGO + Confirmar Reserva
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: AppTheme.cardDark,
                border: Border(top: BorderSide(color: AppTheme.borderSubtle)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'RESUMEN DE PAGO',
                            style: TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              const Text(
                                'Total: ',
                                style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
                              ),
                              Text(
                                'S/ ${_precioFinal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: AppTheme.goldLight,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: _slotSeleccionado != null
                                ? [
                                    BoxShadow(
                                      color: AppTheme.goldPrimary.withValues(alpha: 0.25),
                                      blurRadius: 16,
                                    ),
                                  ]
                                : null,
                          ),
                          child: ElevatedButton(
                            onPressed: (_submitting || _slotSeleccionado == null)
                                ? null
                                : _confirmarReserva,
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: _submitting
                                ? const SizedBox(
                                    height: 19,
                                    width: 19,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.3,
                                      color: AppTheme.bgCharcoal,
                                    ),
                                  )
                                : const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.check_circle_outline_rounded, size: 18),
                                        SizedBox(width: 6),
                                        Text('Confirmar Reserva'),
                                      ],
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    children: [
                      Icon(Icons.chat_bubble_outline_rounded,
                          size: 13, color: AppTheme.mutedText),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Recibirás confirmación y recordatorio automático vía WhatsApp',
                          style: TextStyle(color: AppTheme.mutedText, fontSize: 11),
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
    );
  }
}

class _EstilistasEnHorarioCard extends StatelessWidget {
  final String horaLabel;
  final List<Usuario> estilistas;
  final int? selectedEstilistaId;
  final ValueChanged<int?> onSelectEstilista;

  const _EstilistasEnHorarioCard({
    required this.horaLabel,
    required this.estilistas,
    required this.selectedEstilistaId,
    required this.onSelectEstilista,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_search_rounded, size: 16, color: AppTheme.goldLight),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Estilistas disponibles para las $horaLabel',
                  style: const TextStyle(
                    color: AppTheme.ivoryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (estilistas.isEmpty)
            const Text(
              'No hay estilistas libres registradas en esta sede para el horario elegido.',
              style: TextStyle(color: AppTheme.mutedText, fontSize: 12),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Cualquiera disponible'),
                  selected: selectedEstilistaId == null,
                  selectedColor: AppTheme.goldPrimary,
                  labelStyle: TextStyle(
                    color: selectedEstilistaId == null ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => onSelectEstilista(null),
                ),
                ...estilistas.map((est) {
                  final sel = selectedEstilistaId == est.id;
                  return ChoiceChip(
                    avatar: CcenteAvatar(user: est, radius: 11),
                    label: Text(est.nombreCompleto),
                    selected: sel,
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: sel ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => onSelectEstilista(est.id),
                  );
                }),
              ],
            ),
        ],
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final String number;
  const _StepBadge(this.number);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        color: AppTheme.goldPrimary,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          number,
          style: const TextStyle(
            color: AppTheme.bgCharcoal,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _SlotGridSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<HorarioSlot> slots;
  final HorarioSlot? selectedSlot;
  final String Function(String) formatTime;
  final ValueChanged<HorarioSlot> onSelect;

  const _SlotGridSection({
    required this.icon,
    required this.title,
    required this.slots,
    required this.selectedSlot,
    required this.formatTime,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final libres = slots.where((s) => s.disponible).length;
    final pocosCupos = libres > 0 && libres <= 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: AppTheme.goldLight),
            const SizedBox(width: 6),
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.mutedText,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: slots.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: ResponsiveLayout.gridColumns(
              context,
              mobile: 3,
              tablet: 4,
              desktop: 5,
            ),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.45,
          ),
          itemBuilder: (context, idx) {
            final slot = slots[idx];
            final enabled = slot.disponible;
            final selected = selectedSlot?.horaInicio == slot.horaInicio;
            final statusText = !enabled
                ? 'Ocupado'
                : selected
                    ? 'SELECCIONADO'
                    : (pocosCupos ? 'Pocos cupos' : 'Libre');

            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: enabled ? () => onSelect(slot) : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: !enabled
                      ? const Color(0xFF121116)
                      : selected
                          ? AppTheme.goldPrimary
                          : AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: !enabled
                        ? AppTheme.borderSubtle.withValues(alpha: 0.6)
                        : selected
                            ? AppTheme.goldLight
                            : AppTheme.borderSubtle,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppTheme.goldPrimary.withValues(alpha: 0.28),
                            blurRadius: 12,
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatTime(slot.horaInicio),
                        maxLines: 1,
                        style: TextStyle(
                          color: !enabled
                              ? AppTheme.mutedText.withValues(alpha: 0.45)
                              : selected
                                  ? AppTheme.bgCharcoal
                                  : AppTheme.ivoryText,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          decoration: !enabled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        statusText,
                        maxLines: 1,
                        style: TextStyle(
                          color: !enabled
                              ? AppTheme.mutedText.withValues(alpha: 0.45)
                              : selected
                                  ? AppTheme.bgCharcoal
                                  : AppTheme.mutedText,
                          fontSize: 9.5,
                          fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
