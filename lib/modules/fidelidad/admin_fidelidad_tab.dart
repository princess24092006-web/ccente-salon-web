import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/fidelidad_model.dart';
import '../../models/usuario_model.dart';
import '../../services/auth_service.dart';
import '../../services/fidelidad_service.dart';
import '../../widgets/responsive_layout.dart';

/// Pestaña de marcación y canje de fidelidad EXCLUSIVA para el rol ADMIN.
class AdminFidelidadTab extends StatefulWidget {
  final List<Sede> sedes;
  final int? sedeFiltro;

  const AdminFidelidadTab({
    super.key,
    required this.sedes,
    this.sedeFiltro,
  });

  @override
  State<AdminFidelidadTab> createState() => _AdminFidelidadTabState();
}

class _AdminFidelidadTabState extends State<AdminFidelidadTab> {
  final _searchCtrl = TextEditingController();
  List<FidelidadClienteResumen> _clientes = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarClientes();
  }

  @override
  void didUpdateWidget(covariant AdminFidelidadTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sedeFiltro != widget.sedeFiltro) {
      _cargarClientes();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarClientes() async {
    if (AuthService.currentUser?.isAdmin != true) {
      setState(() {
        _loading = false;
        _error = 'Acceso restringido exclusivamente al rol ADMINISTRADOR.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await FidelidadService.getClientes(
        query: _searchCtrl.text,
        sedeId: widget.sedeFiltro,
      );
      if (!mounted) return;
      setState(() => _clientes = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _abrirDetalleCliente(FidelidadClienteResumen cli) async {
    if (AuthService.currentUser?.isAdmin != true) return;
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _AdminFidelidadDetalleDialog(
        clienteId: cli.clienteId,
        sedes: widget.sedes,
        sedeInicialId: widget.sedeFiltro ?? cli.sedeFidelidadId ?? cli.sedeId,
      ),
    );
    if (changed == true) {
      await _cargarClientes();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (AuthService.currentUser?.isAdmin != true) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Acceso restringido exclusivamente al rol ADMINISTRADOR.',
            style: TextStyle(color: AppTheme.crimsonErr, fontWeight: FontWeight.w700),
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Buscar clienta por nombre, correo o celular...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _cargarClientes();
                            },
                            icon: const Icon(Icons.close_rounded),
                          )
                        : null,
                  ),
                  onSubmitted: (_) => _cargarClientes(),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _cargarClientes,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Buscar'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary))
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _cargarClientes,
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _clientes.isEmpty
                      ? const Center(
                          child: Text(
                            'No se encontraron clientas registradas.',
                            style: TextStyle(color: AppTheme.mutedText),
                          ),
                        )
                      : RefreshIndicator(
                          color: AppTheme.goldPrimary,
                          onRefresh: _cargarClientes,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final cols = ResponsiveLayout.gridColumns(
                                context,
                                mobile: 1,
                                tablet: 2,
                                desktop: 3,
                              );
                              if (cols == 1) {
                                return ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                                  itemCount: _clientes.length,
                                  itemBuilder: (ctx, i) => _buildClienteCard(_clientes[i]),
                                );
                              }
                              return GridView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: cols,
                                  mainAxisExtent: 172,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                ),
                                itemCount: _clientes.length,
                                itemBuilder: (ctx, i) => _buildClienteCard(_clientes[i]),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildClienteCard(FidelidadClienteResumen cli) {
    final listo = cli.listoParaCanje;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: AppTheme.goldPrimary.withValues(alpha: 0.2),
                  child: Text(
                    cli.nombreCompleto.isNotEmpty
                        ? cli.nombreCompleto.substring(0, 1).toUpperCase()
                        : 'C',
                    style: const TextStyle(
                      color: AppTheme.goldLight,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        cli.nombreCompleto,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.ivoryText,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${cli.telefono.isEmpty ? cli.email : cli.telefono}'
                        '${(cli.sedeFidelidadNombre ?? cli.sedeNombre) != null ? ' · Sede ${cli.sedeFidelidadNombre ?? cli.sedeNombre}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: listo ? AppTheme.emeraldBg : AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: listo ? AppTheme.emeraldOk : AppTheme.goldPrimary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '${cli.sellosActuales}/${cli.metaSellos}',
                    style: TextStyle(
                      color: listo ? AppTheme.emeraldOk : AppTheme.goldLight,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (cli.sellosActuales / cli.metaSellos).clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: AppTheme.surfaceElevated,
                valueColor: AlwaysStoppedAnimation(
                  listo ? AppTheme.emeraldOk : AppTheme.goldPrimary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'Citas: ${cli.citasCompletadas} · Canjes: ${cli.canjesTotales}',
                  style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: () => _abrirDetalleCliente(cli),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.verified_outlined, size: 15),
                  label: const Text('Marcar / Canjear', style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminFidelidadDetalleDialog extends StatefulWidget {
  final int clienteId;
  final List<Sede> sedes;
  final int? sedeInicialId;

  const _AdminFidelidadDetalleDialog({
    required this.clienteId,
    required this.sedes,
    this.sedeInicialId,
  });

  @override
  State<_AdminFidelidadDetalleDialog> createState() =>
      _AdminFidelidadDetalleDialogState();
}

class _AdminFidelidadDetalleDialogState extends State<_AdminFidelidadDetalleDialog> {
  FidelidadDetalle? _detalle;
  bool _loading = true;
  bool _saving = false;
  bool _changed = false;
  int? _citaSeleccionadaId;
  int? _sedeSeleccionadaId;
  final _notaCtrl = TextEditingController();
  final _canjeMsgCtrl = TextEditingController(text: 'TU TARJETA YA FUE CANJEADA');

  @override
  void initState() {
    super.initState();
    _sedeSeleccionadaId = widget.sedeInicialId ??
        (widget.sedes.isNotEmpty ? widget.sedes.first.id : null);
    _loadDetalle(sedeId: _sedeSeleccionadaId);
  }

  @override
  void dispose() {
    _notaCtrl.dispose();
    _canjeMsgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDetalle({int? sedeId}) async {
    setState(() => _loading = true);
    try {
      final d = await FidelidadService.getClienteDetalle(
        widget.clienteId,
        sedeId: sedeId ?? _sedeSeleccionadaId,
      );
      if (!mounted) return;
      final sinMarcar = d.citasCompletadas.where((c) => !c.yaMarcada).toList();
      setState(() {
        _detalle = d;
        _sedeSeleccionadaId = d.sedeActualId ??
            d.cuenta.sedeId ??
            sedeId ??
            d.sedeId ??
            (widget.sedes.isNotEmpty ? widget.sedes.first.id : null);
        _citaSeleccionadaId = sinMarcar.isNotEmpty ? sinMarcar.first.id : null;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _marcarSello() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final d = await FidelidadService.marcarSello(
        clienteId: widget.clienteId,
        citaId: _citaSeleccionadaId,
        sedeId: _sedeSeleccionadaId,
        nota: _notaCtrl.text,
      );
      if (!mounted) return;
      _notaCtrl.clear();
      final sinMarcar = d.citasCompletadas.where((c) => !c.yaMarcada).toList();
      setState(() {
        _detalle = d;
        _changed = true;
        _citaSeleccionadaId = sinMarcar.isNotEmpty ? sinMarcar.first.id : null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sello de fidelidad marcado correctamente.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _eliminarUltimaMarcacion() async {
    if (_saving) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Quitar última marcación'),
        content: Text(
          '¿Deseas eliminar el último sello marcado en Sede ${_detalle?.sedeActualNombre ?? 'actual'}?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimsonErr,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final d = await FidelidadService.eliminarUltimaMarcacion(
        clienteId: widget.clienteId,
        sedeId: _sedeSeleccionadaId,
      );
      if (!mounted) return;
      final sinMarcar = d.citasCompletadas.where((c) => !c.yaMarcada).toList();
      setState(() {
        _detalle = d;
        _changed = true;
        _citaSeleccionadaId = sinMarcar.isNotEmpty ? sinMarcar.first.id : null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Última marcación eliminada correctamente.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _eliminarMovimiento(FidelidadMovimiento mov) async {
    if (_saving) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar marcación'),
        content: Text(
          '¿Eliminar esta marcación (+${mov.cantidad}) de la tarjeta?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.crimsonErr,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _saving = true);
    try {
      final d = await FidelidadService.eliminarMarcacionMovimiento(mov.id);
      if (!mounted) return;
      final sinMarcar = d.citasCompletadas.where((c) => !c.yaMarcada).toList();
      setState(() {
        _detalle = d;
        _changed = true;
        _citaSeleccionadaId = sinMarcar.isNotEmpty ? sinMarcar.first.id : null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Marcación eliminada de la tarjeta.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _canjear() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final d = await FidelidadService.canjearRecompensa(
        clienteId: widget.clienteId,
        sedeId: _sedeSeleccionadaId,
        nota: _notaCtrl.text,
        mensajeNotificacion: _canjeMsgCtrl.text.trim().isEmpty
            ? 'TU TARJETA YA FUE CANJEADA'
            : _canjeMsgCtrl.text.trim(),
      );
      if (!mounted) return;
      _notaCtrl.clear();
      setState(() {
        _detalle = d;
        _changed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Canje registrado y enviado a la bandeja de la clienta.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalle = _detalle;
    final puedeQuitar = detalle != null &&
        detalle.cuenta.sellosActuales > 0 &&
        detalle.movimientos.any((m) => m.tipo == 'MARCACION');

    return AlertDialog(
      title: Text(detalle?.clienteNombre ?? 'Fidelidad Admin'),
      content: SizedBox(
        width: 500,
        child: _loading || detalle == null
            ? const SizedBox(
                height: 160,
                child: Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary)),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (detalle.cuentasPorSede.length > 1) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: detalle.cuentasPorSede.map((cs) {
                          final sel = cs.sedeId == _sedeSeleccionadaId;
                          return ChoiceChip(
                            label: Text('Sede ${cs.sedeNombre}: ${cs.sellosActuales}/${cs.metaSellos}'),
                            selected: sel,
                            selectedColor: AppTheme.goldPrimary,
                            labelStyle: TextStyle(
                              color: sel ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                            onSelected: _saving
                                ? null
                                : (_) {
                                    setState(() => _sedeSeleccionadaId = cs.sedeId);
                                    _loadDetalle(sedeId: cs.sedeId);
                                  },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'SELLOS EN SEDE ${(detalle.sedeActualNombre ?? 'ACTUAL').toUpperCase()}',
                                  style: const TextStyle(
                                    color: AppTheme.mutedText,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${detalle.cuenta.sellosActuales} / ${detalle.cuenta.metaSellos}',
                                  style: const TextStyle(
                                    color: AppTheme.goldLight,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'Histórico sede: ${detalle.cuenta.sellosTotales} · Canjes: ${detalle.cuenta.canjesTotales}',
                                  style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          if (detalle.cuenta.listoParaCanje)
                            ElevatedButton.icon(
                              onPressed: _saving ? null : _canjear,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.emeraldOk,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.card_giftcard_rounded, size: 17),
                              label: const Text('Canjear'),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (widget.sedes.isNotEmpty)
                      DropdownButtonFormField<int?>(
                        key: ValueKey('sede_$_sedeSeleccionadaId'),
                        initialValue: widget.sedes.any((s) => s.id == _sedeSeleccionadaId)
                            ? _sedeSeleccionadaId
                            : widget.sedes.first.id,
                        decoration: const InputDecoration(
                          labelText: 'Sede de tarjeta (independiente)',
                        ),
                        items: widget.sedes
                            .map((s) => DropdownMenuItem<int?>(
                                  value: s.id,
                                  child: Text('Sede ${s.nombre}'),
                                ))
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) {
                                if (v == null) return;
                                setState(() => _sedeSeleccionadaId = v);
                                _loadDetalle(sedeId: v);
                              },
                      ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<int?>(
                      initialValue: _citaSeleccionadaId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Asociar a cita completada (opcional)'),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Marcación directa sin cita específica'),
                        ),
                        ...detalle.citasCompletadas
                            .where((c) => !c.yaMarcada)
                            .map((c) => DropdownMenuItem<int?>(
                                  value: c.id,
                                  child: Text(
                                    '${c.fechaCita} ${c.horaInicio} · ${c.servicioNombre} (${c.sedeNombre})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )),
                      ],
                      onChanged: (v) => setState(() => _citaSeleccionadaId = v),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nota / motivo (opcional)',
                        hintText: 'Ej. Alisado japonés completado',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _canjeMsgCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Mensaje a bandeja de clienta al canjear',
                        hintText: 'TU TARJETA YA FUE CANJEADA',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _saving ? null : _marcarSello,
                            icon: const Icon(Icons.add_task_rounded, size: 18),
                            label: Text(_saving ? 'Guardando...' : 'Marcar +1 Sello'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: (_saving || !puedeQuitar) ? null : _eliminarUltimaMarcacion,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.crimsonErr,
                            side: BorderSide(
                              color: (_saving || !puedeQuitar)
                                  ? AppTheme.borderSubtle
                                  : AppTheme.crimsonErr.withValues(alpha: 0.55),
                            ),
                          ),
                          icon: const Icon(Icons.remove_circle_outline_rounded, size: 17),
                          label: const Text('-1 Quitar'),
                        ),
                      ],
                    ),
                    if (detalle.movimientos.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'HISTORIAL RECIENTE EN ESTA SEDE',
                        style: TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...detalle.movimientos.take(8).map((m) {
                        final isCanje = m.tipo == 'CANJE';
                        final isMarcacion = m.tipo == 'MARCACION';
                        final canDelete = isMarcacion &&
                            detalle.cuenta.sellosActuales >= m.cantidad;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Icon(
                                isCanje ? Icons.redeem_rounded : Icons.verified_rounded,
                                size: 15,
                                color: isCanje ? AppTheme.emeraldOk : AppTheme.goldLight,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${m.tipo} (${m.cantidad > 0 ? '+${m.cantidad}' : '${m.cantidad}'})'
                                  '${m.nota != null ? ' · ${m.nota}' : ''}',
                                  style: const TextStyle(color: AppTheme.ivoryText, fontSize: 12),
                                ),
                              ),
                              if (canDelete)
                                IconButton(
                                  tooltip: 'Eliminar marcación',
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                                  onPressed: _saving ? null : () => _eliminarMovimiento(m),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: AppTheme.crimsonErr,
                                  ),
                                ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _changed),
          child: const Text('Cerrar'),
        ),
      ],
    );
  }
}
