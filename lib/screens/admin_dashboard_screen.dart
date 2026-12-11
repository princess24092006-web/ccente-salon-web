import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/servicio_model.dart';
import '../models/usuario_model.dart';
import '../modules/fidelidad/admin_fidelidad_tab.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../widgets/ccente_brand.dart';
import '../widgets/password_strength_indicator.dart';
import '../widgets/responsive_layout.dart';
import 'editar_perfil_screen.dart';
import 'gestion_calendario_screen.dart';
import 'login_screen.dart';
import 'role_router.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static const _hairCategories = [
    'Alisados',
    'Tratamientos',
    'Botox',
    'Color',
    'Mechas',
    'Corte',
    'Maquillaje',
    'Peinado',
  ];

  int _tabIndex = 0;
  int? _sedeFiltro;
  bool _equipoSubTabSedes = false;
  String _clientesFiltro = 'all';

  AdminResumen? _resumen;
  List<Sede> _sedes = [];
  List<Servicio> _servicios = [];
  List<Promocion> _promociones = [];
  List<Usuario> _usuarios = [];
  List<Usuario> _clientesAdmin = [];

  bool _loadingCrud = false;

  bool get _isAdmin => AuthService.currentUser?.isAdmin == true;

  @override
  void initState() {
    super.initState();
    _cargarResumenYCatalogo();
  }

  Future<void> _cargarResumenYCatalogo() async {
    setState(() => _loadingCrud = true);
    try {
      final results = await Future.wait([
        AdminService.getResumen(sedeId: _sedeFiltro),
        AdminService.getSedesAdmin(),
        AdminService.getServiciosAdmin(),
        AdminService.getPromocionesAdmin(sedeId: _sedeFiltro),
        AdminService.getUsuarios(sedeId: _sedeFiltro),
        AdminService.getClientesAdmin(sedeId: _sedeFiltro),
      ]);
      if (!mounted) return;
      setState(() {
        _resumen = results[0] as AdminResumen;
        _sedes = results[1] as List<Sede>;
        _servicios = results[2] as List<Servicio>;
        _promociones = results[3] as List<Promocion>;
        _usuarios = results[4] as List<Usuario>;
        _clientesAdmin = results[5] as List<Usuario>;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _loadingCrud = false);
    }
  }

  void _logout() {
    AuthService.logout();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _abrirServicioForm({Servicio? servicio}) async {
    final nombreCtrl = TextEditingController(text: servicio?.nombre ?? '');
    final initialCat = servicio != null && _hairCategories.contains(servicio.categoria)
        ? servicio.categoria
        : 'Alisados';
    String categoria = initialCat;
    final catCustomCtrl = TextEditingController(
      text: servicio != null && !_hairCategories.contains(servicio.categoria)
          ? servicio.categoria
          : '',
    );
    final descCtrl = TextEditingController(text: servicio?.descripcion ?? '');
    final cabelloCtrl = TextEditingController(text: servicio?.tipoCabelloCompatible ?? '');
    final precioCtrl = TextEditingController(
      text: servicio != null ? servicio.precioBase.toStringAsFixed(2) : '',
    );
    final durCtrl = TextEditingController(
      text: servicio != null ? servicio.duracionBaseMin.toString() : '60',
    );
    bool estado = servicio?.estado ?? true;

    final sedesActivas = _sedes.where((s) => s.activo).toList();
    final Map<int, bool> sedeActivaMap = {};
    final Map<int, TextEditingController> sedePrecioCtrl = {};
    final Map<int, TextEditingController> sedeDurCtrl = {};

    Uint8List? pickedImagenBytes;
    String? pickedImagenFilename;
    bool quitarImagen = false;
    final existingImagenUrl = ApiConfig.resolveMediaUrl(servicio?.imagenUrl);

    for (final s in sedesActivas) {
      final existingCfg = servicio?.sedesConfig
          .where((c) => c.sedeId == s.id)
          .cast<ServicioSedeConfig?>()
          .firstWhere((_) => true, orElse: () => null);
      sedeActivaMap[s.id] = existingCfg?.activo ?? true;
      sedePrecioCtrl[s.id] = TextEditingController(
        text: existingCfg?.precioOverride?.toStringAsFixed(2) ?? '',
      );
      sedeDurCtrl[s.id] = TextEditingController(
        text: existingCfg?.duracionOverrideMin?.toString() ?? '',
      );
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(servicio == null ? 'Nuevo Servicio Capilar' : 'Editar Servicio Capilar'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 68,
                            height: 68,
                            color: AppTheme.cardDark,
                            child: pickedImagenBytes != null
                                ? Image.memory(pickedImagenBytes!, fit: BoxFit.cover)
                                : (!quitarImagen && existingImagenUrl != null)
                                    ? Image.network(
                                        existingImagenUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.content_cut_rounded,
                                          color: AppTheme.goldLight,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: AppTheme.goldLight,
                                      ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final file = await ImagePicker().pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 1280,
                                    imageQuality: 85,
                                  );
                                  if (file == null) return;
                                  final bytes = await file.readAsBytes();
                                  setLocal(() {
                                    pickedImagenBytes = bytes;
                                    pickedImagenFilename =
                                        file.name.isNotEmpty ? file.name : 'servicio.jpg';
                                    quitarImagen = false;
                                  });
                                },
                                icon: const Icon(Icons.image_outlined, size: 16),
                                label: Text(
                                  pickedImagenBytes != null ||
                                          (!quitarImagen && existingImagenUrl != null)
                                      ? 'Cambiar imagen'
                                      : 'Subir imagen',
                                ),
                              ),
                              if (pickedImagenBytes != null ||
                                  (!quitarImagen && existingImagenUrl != null))
                                TextButton(
                                  onPressed: () => setLocal(() {
                                    pickedImagenBytes = null;
                                    pickedImagenFilename = null;
                                    quitarImagen = true;
                                  }),
                                  child: const Text(
                                    'Quitar',
                                    style: TextStyle(color: AppTheme.crimsonErr),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre del servicio capilar *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: categoria,
                    decoration: const InputDecoration(labelText: 'Categoría capilar *'),
                    items: _hairCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setLocal(() => categoria = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: precioCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Precio Base (S/) *'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: durCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Duración (min) *'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: cabelloCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de cabello compatible (opcional)',
                      hintText: 'Ej. Todo tipo / Cabello tinturado',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Servicio activo globalmente'),
                    value: estado,
                    activeThumbColor: AppTheme.goldPrimary,
                    onChanged: (v) => setLocal(() => estado = v),
                  ),
                  if (sedesActivas.isNotEmpty) ...[
                    const Divider(height: 20),
                    const Text(
                      'DISPONIBILIDAD Y PRECIO POR SEDE',
                      style: TextStyle(
                        color: AppTheme.goldLight,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...sedesActivas.map((s) {
                      final isOn = sedeActivaMap[s.id] ?? true;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Column(
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              title: Text(
                                'Sede ${s.nombre}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                s.direccion ?? 'Huancayo',
                                style: const TextStyle(fontSize: 11, color: AppTheme.mutedText),
                              ),
                              value: isOn,
                              activeThumbColor: AppTheme.goldPrimary,
                              onChanged: (v) => setLocal(() => sedeActivaMap[s.id] = v),
                            ),
                            if (isOn)
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: sedePrecioCtrl[s.id],
                                      keyboardType:
                                          const TextInputType.numberWithOptions(decimal: true),
                                      decoration: const InputDecoration(
                                        labelText: 'Precio sede (opc.)',
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: sedeDurCtrl[s.id],
                                      keyboardType: TextInputType.number,
                                      decoration: const InputDecoration(
                                        labelText: 'Minutos sede (opc.)',
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ],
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
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                final nombre = nombreCtrl.text.trim();
                final precio = double.tryParse(precioCtrl.text.trim()) ?? -1;
                final dur = int.tryParse(durCtrl.text.trim()) ?? 0;
                if (nombre.isEmpty || precio < 0 || dur <= 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Completa nombre, precio y duración válidos.')),
                  );
                  return;
                }
                final sedesConfig = sedesActivas.map((s) {
                  final pOv = double.tryParse(sedePrecioCtrl[s.id]!.text.trim());
                  final dOv = int.tryParse(sedeDurCtrl[s.id]!.text.trim());
                  return ServicioSedeConfig(
                    sedeId: s.id,
                    sedeNombre: s.nombre,
                    activo: sedeActivaMap[s.id] ?? true,
                    precioOverride: pOv,
                    duracionOverrideMin: dOv,
                  );
                }).toList();

                try {
                  await AdminService.guardarServicio(
                    id: servicio?.id,
                    nombre: nombre,
                    categoria: catCustomCtrl.text.trim().isNotEmpty
                        ? catCustomCtrl.text.trim()
                        : categoria,
                    descripcion: descCtrl.text.trim(),
                    precioBase: precio,
                    duracionBaseMin: dur,
                    tipoCabelloCompatible: cabelloCtrl.text.trim().isEmpty
                        ? null
                        : cabelloCtrl.text.trim(),
                    imagenBytes: pickedImagenBytes,
                    imagenFilename: pickedImagenFilename,
                    quitarImagen: quitarImagen,
                    estado: estado,
                    sedesConfig: sedesConfig,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
                    );
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await _cargarResumenYCatalogo();
    }
  }

  Future<void> _abrirPromoForm({Promocion? promo}) async {
    final tituloCtrl = TextEditingController(text: promo?.titulo ?? '');
    final descCtrl = TextEditingController(text: promo?.descripcion ?? '');
    final precioOfertaCtrl = TextEditingController(
      text: promo != null ? promo.precioOferta.toStringAsFixed(2) : '',
    );
    int? sedeId = promo?.sedeId ?? _sedeFiltro;
    int? servicioId = promo?.servicioId;
    String fechaInicio = promo?.fechaInicio ?? _isoDate(DateTime.now());
    String fechaFin =
        promo?.fechaFin ?? _isoDate(DateTime.now().add(const Duration(days: 30)));
    bool activo = promo?.activo ?? true;
    Uint8List? pickedPromoBytes;
    String? pickedPromoFilename;
    bool quitarPromoImg = false;
    final existingPromoImgUrl = ApiConfig.resolveMediaUrl(promo?.imagenUrl);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(promo == null ? 'Nueva Promoción' : 'Editar Promoción'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 68,
                            height: 68,
                            color: AppTheme.cardDark,
                            child: pickedPromoBytes != null
                                ? Image.memory(pickedPromoBytes!, fit: BoxFit.cover)
                                : (!quitarPromoImg && existingPromoImgUrl != null)
                                    ? Image.network(
                                        existingPromoImgUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.local_offer_outlined,
                                          color: AppTheme.goldLight,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: AppTheme.goldLight,
                                      ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final file = await ImagePicker().pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 1280,
                                    imageQuality: 85,
                                  );
                                  if (file == null) return;
                                  final bytes = await file.readAsBytes();
                                  setLocal(() {
                                    pickedPromoBytes = bytes;
                                    pickedPromoFilename =
                                        file.name.isNotEmpty ? file.name : 'promo.jpg';
                                    quitarPromoImg = false;
                                  });
                                },
                                icon: const Icon(Icons.image_outlined, size: 16),
                                label: Text(
                                  pickedPromoBytes != null ||
                                          (!quitarPromoImg && existingPromoImgUrl != null)
                                      ? 'Cambiar foto'
                                      : 'Subir foto',
                                ),
                              ),
                              if (pickedPromoBytes != null ||
                                  (!quitarPromoImg && existingPromoImgUrl != null))
                                TextButton(
                                  onPressed: () => setLocal(() {
                                    pickedPromoBytes = null;
                                    pickedPromoFilename = null;
                                    quitarPromoImg = true;
                                  }),
                                  child: const Text(
                                    'Quitar',
                                    style: TextStyle(color: AppTheme.crimsonErr),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tituloCtrl,
                    decoration: const InputDecoration(labelText: 'Título de promoción *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Descripción *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: sedeId,
                    decoration: const InputDecoration(labelText: 'Sede aplicable'),
                    items: [
                      const DropdownMenuItem<int?>(value: null, child: Text('Todas las sedes')),
                      ..._sedes.map((s) => DropdownMenuItem<int?>(
                            value: s.id,
                            child: Text('Sede ${s.nombre}'),
                          )),
                    ],
                    onChanged: (v) => setLocal(() => sedeId = v),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: _servicios.any((s) => s.id == servicioId) ? servicioId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Servicio capilar vinculado (opcional)'),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Promoción general / elegible en reserva'),
                      ),
                      ..._servicios
                          .where((s) => s.estado)
                          .map((s) => DropdownMenuItem<int?>(
                                value: s.id,
                                child: Text('${s.nombre} (S/ ${s.precioBase.toStringAsFixed(0)})'),
                              )),
                    ],
                    onChanged: (v) => setLocal(() => servicioId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: precioOfertaCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Precio Oferta (S/) *'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final initial = DateTime.tryParse(fechaInicio) ?? DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: initial,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setLocal(() => fechaInicio = _isoDate(picked));
                            }
                          },
                          icon: const Icon(Icons.date_range_rounded, size: 16),
                          label: Text('Inicio: $fechaInicio', style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final initial = DateTime.tryParse(fechaFin) ?? DateTime.now();
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: initial,
                              firstDate: DateTime(2024),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setLocal(() => fechaFin = _isoDate(picked));
                            }
                          },
                          icon: const Icon(Icons.event_available_rounded, size: 16),
                          label: Text('Fin: $fechaFin', style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Activa'),
                    value: activo,
                    activeThumbColor: AppTheme.goldPrimary,
                    onChanged: (v) => setLocal(() => activo = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                final precio = double.tryParse(precioOfertaCtrl.text.trim()) ?? -1;
                if (tituloCtrl.text.trim().isEmpty || precio < 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(content: Text('Ingresa título y precio de oferta válido.')),
                  );
                  return;
                }
                if (fechaInicio.compareTo(fechaFin) > 0) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('La fecha de inicio no puede ser posterior a la fecha de fin.'),
                      backgroundColor: AppTheme.crimsonErr,
                    ),
                  );
                  return;
                }
                try {
                  await AdminService.guardarPromocion(
                    id: promo?.id,
                    titulo: tituloCtrl.text.trim(),
                    descripcion: descCtrl.text.trim().isEmpty
                        ? tituloCtrl.text.trim()
                        : descCtrl.text.trim(),
                    precioOferta: precio,
                    sedeId: sedeId,
                    servicioId: servicioId,
                    fechaInicio: fechaInicio,
                    fechaFin: fechaFin,
                    imagenBytes: pickedPromoBytes,
                    imagenFilename: pickedPromoFilename,
                    quitarImagen: quitarPromoImg,
                    activo: activo,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
                    );
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await _cargarResumenYCatalogo();
    }
  }

  Future<void> _abrirUsuarioForm({Usuario? usuario, String defaultRol = 'ESTILISTA'}) async {
    final nombreCtrl = TextEditingController(text: usuario?.nombreCompleto ?? '');
    final dniCtrl = TextEditingController(text: usuario?.dni ?? '');
    final emailCtrl = TextEditingController(text: usuario?.email ?? '');
    final telCtrl = TextEditingController(text: usuario?.telefono ?? '');
    final passCtrl = TextEditingController(text: '');
    String rol = usuario?.rol ?? defaultRol;
    int? sedeId = usuario?.sedeId ?? (_sedes.isNotEmpty ? _sedes.first.id : null);
    Uint8List? pickedAvatarBytes;
    String? pickedAvatarFilename;
    bool quitarAvatar = false;
    final existingAvatarUrl = ApiConfig.resolveMediaUrl(usuario?.avatarUrl);

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(usuario == null ? 'Nuevo Usuario / Personal' : 'Editar Usuario'),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        ClipOval(
                          child: Container(
                            width: 56,
                            height: 56,
                            color: AppTheme.cardDark,
                            child: pickedAvatarBytes != null
                                ? Image.memory(pickedAvatarBytes!, fit: BoxFit.cover)
                                : (!quitarAvatar && existingAvatarUrl != null)
                                    ? Image.network(
                                        existingAvatarUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                          Icons.person_outline_rounded,
                                          color: AppTheme.goldLight,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person_outline_rounded,
                                        color: AppTheme.goldLight,
                                      ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final file = await ImagePicker().pickImage(
                                    source: ImageSource.gallery,
                                    maxWidth: 1024,
                                    imageQuality: 85,
                                  );
                                  if (file == null) return;
                                  final bytes = await file.readAsBytes();
                                  setLocal(() {
                                    pickedAvatarBytes = bytes;
                                    pickedAvatarFilename =
                                        file.name.isNotEmpty ? file.name : 'avatar.jpg';
                                    quitarAvatar = false;
                                  });
                                },
                                icon: const Icon(Icons.camera_alt_outlined, size: 16),
                                label: Text(
                                  pickedAvatarBytes != null ||
                                          (!quitarAvatar && existingAvatarUrl != null)
                                      ? 'Cambiar foto'
                                      : 'Subir foto',
                                ),
                              ),
                              if (pickedAvatarBytes != null ||
                                  (!quitarAvatar && existingAvatarUrl != null))
                                TextButton(
                                  onPressed: () => setLocal(() {
                                    pickedAvatarBytes = null;
                                    pickedAvatarFilename = null;
                                    quitarAvatar = true;
                                  }),
                                  child: const Text(
                                    'Quitar',
                                    style: TextStyle(color: AppTheme.crimsonErr),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre completo *'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: dniCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'Número de DNI *',
                      hintText: '8 dígitos (Ej. 71234567)',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Correo *',
                      helperText: rol != 'CLIENTE'
                          ? 'Obligatorio usar dominio @ccentesalon.com para personal'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Teléfono *'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: rol,
                    decoration: const InputDecoration(labelText: 'Rol'),
                    items: const [
                      DropdownMenuItem(value: 'ESTILISTA', child: Text('ESTILISTA')),
                      DropdownMenuItem(value: 'ASISTENTE', child: Text('ASISTENTE')),
                      DropdownMenuItem(value: 'ADMIN', child: Text('ADMINISTRADOR (ADMIN)')),
                      DropdownMenuItem(value: 'CLIENTE', child: Text('CLIENTE')),
                    ],
                    onChanged: (v) {
                      if (v != null) setLocal(() => rol = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int?>(
                    initialValue: sedeId,
                    decoration: const InputDecoration(labelText: 'Sede'),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Todas / Sin sede fija'),
                      ),
                      ..._sedes.map((s) => DropdownMenuItem<int?>(
                            value: s.id,
                            child: Text('Sede ${s.nombre}'),
                          )),
                    ],
                    onChanged: (v) => setLocal(() => sedeId = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    onChanged: (_) => setLocal(() {}),
                    decoration: InputDecoration(
                      labelText: usuario == null
                          ? 'Contraseña inicial * (estándar estricto)'
                          : 'Nueva contraseña (opcional · estándar estricto)',
                    ),
                  ),
                  if (usuario == null || passCtrl.text.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    PasswordStrengthIndicator(password: passCtrl.text),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (nombreCtrl.text.trim().isEmpty || emailCtrl.text.trim().isEmpty) return;
                final cleanDni = AuthService.normalizeDni(dniCtrl.text);
                if (!AuthService.isValidDni(cleanDni)) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Ingresa un número de DNI válido (8 dígitos).'),
                      backgroundColor: AppTheme.crimsonErr,
                    ),
                  );
                  return;
                }
                final cleanEmail = emailCtrl.text.trim().toLowerCase();
                if (rol != 'CLIENTE' && !cleanEmail.endsWith('@ccentesalon.com')) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'El correo del personal debe terminar en @ccentesalon.com.',
                      ),
                      backgroundColor: AppTheme.crimsonErr,
                    ),
                  );
                  return;
                }
                if (usuario == null || passCtrl.text.trim().isNotEmpty) {
                  final strength = evaluatePasswordStrength(passCtrl.text.trim());
                  if (!strength.meetsStandards) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Contraseña ${strength.label}: cumple los 5 estándares de seguridad.',
                        ),
                        backgroundColor: AppTheme.crimsonErr,
                      ),
                    );
                    return;
                  }
                }
                try {
                  if (usuario == null) {
                    await AdminService.crearUsuario(
                      nombreCompleto: nombreCtrl.text.trim(),
                      dni: cleanDni,
                      email: emailCtrl.text.trim(),
                      telefono:
                          telCtrl.text.trim().isEmpty ? '000000000' : telCtrl.text.trim(),
                      password: passCtrl.text.trim(),
                      rol: rol,
                      sedeId: sedeId,
                      avatarBytes: pickedAvatarBytes,
                      avatarFilename: pickedAvatarFilename,
                    );
                  } else {
                    await AdminService.actualizarUsuario(
                      id: usuario.id,
                      nombreCompleto: nombreCtrl.text.trim(),
                      dni: cleanDni,
                      email: cleanEmail,
                      telefono:
                          telCtrl.text.trim().isEmpty ? '000000000' : telCtrl.text.trim(),
                      rol: rol,
                      sedeId: sedeId,
                      password: passCtrl.text,
                      avatarBytes: pickedAvatarBytes,
                      avatarFilename: pickedAvatarFilename,
                      quitarAvatar: quitarAvatar,
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
                    );
                  }
                }
              },
              child: Text(usuario == null ? 'Crear' : 'Guardar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await _cargarResumenYCatalogo();
    }
  }

  Future<void> _abrirSedeForm(Sede sede) async {
    final nombreCtrl = TextEditingController(text: sede.nombre);
    final dirCtrl = TextEditingController(text: sede.direccion ?? '');
    final telCtrl = TextEditingController(text: sede.telefono ?? '');
    bool activo = sede.activo;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Editar Sede ${sede.nombre}'),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreCtrl,
                  decoration: const InputDecoration(labelText: 'Nombre de sede *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dirCtrl,
                  decoration: const InputDecoration(labelText: 'Dirección *'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: telCtrl,
                  decoration: const InputDecoration(labelText: 'Teléfono'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sede activa'),
                  value: activo,
                  activeThumbColor: AppTheme.goldPrimary,
                  onChanged: (v) => setLocal(() => activo = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (nombreCtrl.text.trim().isEmpty || dirCtrl.text.trim().isEmpty) return;
                try {
                  await AdminService.actualizarSede(
                    id: sede.id,
                    nombre: nombreCtrl.text.trim(),
                    direccion: dirCtrl.text.trim(),
                    telefono: telCtrl.text.trim(),
                    activo: activo,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
                    );
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      await _cargarResumenYCatalogo();
    }
  }

  List<_NavItem> get _navItems => [
        const _NavItem(
          icon: Icons.calendar_month_outlined,
          selectedIcon: Icons.calendar_month_rounded,
          label: 'Agenda',
        ),
        const _NavItem(
          icon: Icons.content_cut_outlined,
          selectedIcon: Icons.content_cut_rounded,
          label: 'Servicios',
        ),
        const _NavItem(
          icon: Icons.local_offer_outlined,
          selectedIcon: Icons.local_offer_rounded,
          label: 'Promos',
        ),
        if (_isAdmin)
          const _NavItem(
            icon: Icons.workspace_premium_outlined,
            selectedIcon: Icons.workspace_premium_rounded,
            label: 'Fidelidad',
          ),
        const _NavItem(
          icon: Icons.people_outline_rounded,
          selectedIcon: Icons.people_rounded,
          label: 'Clientes',
        ),
        const _NavItem(
          icon: Icons.store_mall_directory_outlined,
          selectedIcon: Icons.store_mall_directory_rounded,
          label: 'Equipo/Sedes',
        ),
      ];

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return const AdminWebOnlyScreen();
    }
    final user = AuthService.currentUser;
    final wide = ResponsiveLayout.isWide(context);
    final desktop = ResponsiveLayout.of(context) == DeviceBreakpoint.desktop;
    final items = _navItems;
    final safeIndex = _tabIndex.clamp(0, items.length - 1);

    final pages = <Widget>[
      GestionCalendarioBody(onAgendaChanged: _cargarResumenYCatalogo),
      _buildServiciosTab(),
      _buildPromocionesTab(),
      if (_isAdmin) AdminFidelidadTab(sedes: _sedes, sedeFiltro: _sedeFiltro),
      _buildClientesTab(),
      _buildEquipoYSedesTab(),
    ];

    final mainContent = Column(
      children: [
        _buildSedeFilterAndResumen(wide: wide),
        Expanded(
          child: IndexedStack(
            index: safeIndex,
            children: pages,
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const CcenteBrandEmblem(size: 32, borderRadius: 8),
            const SizedBox(width: 9),
            CcenteAvatar(
              user: user,
              radius: 16,
              showEditBadge: true,
              onTap: () async {
                final updated = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const EditarPerfilScreen()),
                );
                if (updated == true && mounted) setState(() {});
              },
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Atelier Admin · CCente Salon Spa'),
                  if (user != null)
                    Text(
                      '${user.nombreCompleto} · ${user.rol}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppTheme.goldLight),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mi perfil y foto',
            onPressed: () async {
              final updated = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const EditarPerfilScreen()),
              );
              if (updated == true && mounted) setState(() {});
            },
            icon: const Icon(Icons.manage_accounts_outlined, color: AppTheme.goldLight),
          ),
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _cargarResumenYCatalogo,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  backgroundColor: const Color(0xFF121116),
                  selectedIndex: safeIndex,
                  extended: desktop,
                  indicatorColor: AppTheme.goldPrimary.withValues(alpha: 0.18),
                  selectedIconTheme: const IconThemeData(color: AppTheme.goldLight),
                  unselectedIconTheme: const IconThemeData(color: AppTheme.mutedText),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.goldLight,
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelTextStyle: const TextStyle(color: AppTheme.mutedText),
                  onDestinationSelected: (i) => setState(() => _tabIndex = i),
                  destinations: items
                      .map((item) => NavigationRailDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: Text(item.label),
                          ))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: mainContent),
              ],
            )
          : mainContent,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: safeIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: items
                  .map((item) => NavigationDestination(
                        icon: Icon(item.icon),
                        selectedIcon: Icon(item.selectedIcon, color: AppTheme.goldLight),
                        label: item.label,
                      ))
                  .toList(),
            ),
    );
  }

  Widget _buildSedeFilterAndResumen({required bool wide}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: const BoxDecoration(
        color: AppTheme.bgCharcoal,
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle, width: 0.8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_sedes.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text('Todas las sedes'),
                    selected: _sedeFiltro == null,
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: _sedeFiltro == null ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => _sedeFiltro = null);
                      _cargarResumenYCatalogo();
                    },
                  ),
                  const SizedBox(width: 8),
                  ..._sedes.map((s) {
                    final sel = _sedeFiltro == s.id;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('Sede ${s.nombre}'),
                        selected: sel,
                        selectedColor: AppTheme.goldPrimary,
                        labelStyle: TextStyle(
                          color: sel ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) {
                          setState(() => _sedeFiltro = sel ? null : s.id);
                          _cargarResumenYCatalogo();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          if (_resumen != null) ...[
            const SizedBox(height: 8),
            wide
                ? Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: _kpiPills(_resumen!),
                  )
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: _kpiPills(_resumen!)),
                  ),
          ],
        ],
      ),
    );
  }

  List<Widget> _kpiPills(AdminResumen r) {
    return [
      _KpiPill(label: 'CITAS HOY', value: '${r.totalActivas}'),
      _KpiPill(
        label: 'SIN ESTILISTA',
        value: '${r.sinAsignar}',
        highlight: r.sinAsignar > 0,
      ),
      _KpiPill(label: 'EN PROCESO', value: '${r.enProceso}'),
      _KpiPill(label: 'PEND. WHATSAPP', value: '${r.pendientesWhatsapp}'),
      _KpiPill(
        label: 'GENERADO HOY',
        value: 'S/ ${r.ingresosEstimados.toStringAsFixed(0)}',
      ),
      ...r.porSede.map(
        (ps) => _KpiPill(
          label: 'SEDE ${ps.sedeNombre.toUpperCase()}',
          value: '${ps.totalActivas} · S/ ${ps.ingresosEstimados.toStringAsFixed(0)}',
        ),
      ),
    ];
  }

  Widget _buildServiciosTab() {
    if (_loadingCrud && _servicios.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppTheme.goldPrimary));
    }

    final serviciosFiltrados = _sedeFiltro == null
        ? _servicios
        : _servicios.where((s) => s.activoEnSede(_sedeFiltro!)).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_servicios',
        backgroundColor: AppTheme.goldPrimary,
        foregroundColor: AppTheme.bgCharcoal,
        onPressed: () => _abrirServicioForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nuevo Servicio'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final cols = ResponsiveLayout.gridColumns(
            context,
            mobile: 1,
            tablet: 2,
            desktop: 3,
          );
          if (cols == 1) {
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
              itemCount: serviciosFiltrados.length,
              itemBuilder: (ctx, idx) => _buildServicioCard(serviciosFiltrados[idx]),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisExtent: 196,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: serviciosFiltrados.length,
            itemBuilder: (ctx, idx) => _buildServicioCard(serviciosFiltrados[idx]),
          );
        },
      ),
    );
  }

  Widget _buildServicioCard(Servicio srv) {
    final srvImgUrl = ApiConfig.resolveMediaUrl(srv.imagenUrl);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (srvImgUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      srvImgUrl,
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    srv.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppTheme.ivoryText,
                      decoration: srv.estado ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: AppTheme.goldLight, size: 20),
                  onPressed: () => _abrirServicioForm(servicio: srv),
                ),
                if (srv.estado)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppTheme.crimsonErr, size: 20),
                    onPressed: () async {
                      await AdminService.eliminarServicio(srv.id);
                      _cargarResumenYCatalogo();
                    },
                  ),
              ],
            ),
            Text(
              '${srv.categoria} · ${srv.duracionBaseMin} min · S/ ${srv.precioBase.toStringAsFixed(2)}'
              '${srv.estado ? '' : ' (Inactivo)'}',
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
            ),
            if (srv.sedesConfig.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: srv.sedesConfig.map((cfg) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      await AdminService.actualizarServicioSede(
                        servicioId: srv.id,
                        sedeId: cfg.sedeId,
                        activo: !cfg.activo,
                        precioOverride: cfg.precioOverride,
                        duracionOverrideMin: cfg.duracionOverrideMin,
                      );
                      _cargarResumenYCatalogo();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: cfg.activo
                            ? AppTheme.emeraldBg
                            : AppTheme.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: cfg.activo
                              ? AppTheme.emeraldOk.withValues(alpha: 0.45)
                              : AppTheme.borderSubtle,
                        ),
                      ),
                      child: Text(
                        '${cfg.sedeNombre}: ${cfg.activo ? 'Activo' : 'Oculto'}'
                        '${cfg.precioOverride != null ? ' · S/ ${cfg.precioOverride!.toStringAsFixed(0)}' : ''}',
                        style: TextStyle(
                          color: cfg.activo ? AppTheme.emeraldOk : AppTheme.mutedText,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPromocionesTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_promos',
        backgroundColor: AppTheme.goldPrimary,
        foregroundColor: AppTheme.bgCharcoal,
        onPressed: () => _abrirPromoForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva Promoción'),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final cols = ResponsiveLayout.gridColumns(
            context,
            mobile: 1,
            tablet: 2,
            desktop: 3,
          );
          if (cols == 1) {
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
              itemCount: _promociones.length,
              itemBuilder: (ctx, idx) => _buildPromoCard(_promociones[idx]),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 88),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisExtent: 170,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: _promociones.length,
            itemBuilder: (ctx, idx) => _buildPromoCard(_promociones[idx]),
          );
        },
      ),
    );
  }

  Widget _buildPromoCard(Promocion promo) {
    final promoImgUrl = ApiConfig.resolveMediaUrl(promo.imagenUrl);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (promoImgUrl != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      promoImgUrl,
                      width: 42,
                      height: 42,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    promo.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppTheme.ivoryText,
                      decoration: promo.activo ? null : TextDecoration.lineThrough,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: AppTheme.goldLight, size: 20),
                  onPressed: () => _abrirPromoForm(promo: promo),
                ),
                if (promo.activo)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppTheme.crimsonErr, size: 20),
                    onPressed: () async {
                      await AdminService.eliminarPromocion(promo.id);
                      _cargarResumenYCatalogo();
                    },
                  ),
              ],
            ),
            Text(
              'Sede: ${promo.sedeNombre} · S/ ${promo.precioOferta.toStringAsFixed(2)} · ${promo.estado}',
              style: const TextStyle(color: AppTheme.goldLight, fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${promo.servicioNombre != null ? 'Servicio: ${promo.servicioNombre} · ' : ''}'
              'Vigencia: ${promo.fechaInicio ?? '-'} a ${promo.fechaFin ?? '-'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClientesTab() {
    final filtered = _clientesAdmin.where((c) {
      return switch (_clientesFiltro) {
        'hoy' => c.registradoHoy,
        'recientes' => c.esReciente || c.registradoHoy,
        'google' => c.metodoRegistro == 'GOOGLE',
        'sin_citas' => c.totalCitas == 0,
        _ => true,
      };
    }).toList();

    final hoyCount = _clientesAdmin.where((c) => c.registradoHoy).length;
    final recientesCount = _clientesAdmin.where((c) => c.esReciente || c.registradoHoy).length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_clientes',
        backgroundColor: AppTheme.goldPrimary,
        foregroundColor: AppTheme.bgCharcoal,
        onPressed: () => _abrirUsuarioForm(defaultRol: 'CLIENTE'),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Registrar Cliente'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text('Todos (${_clientesAdmin.length})'),
                    selected: _clientesFiltro == 'all',
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: _clientesFiltro == 'all' ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _clientesFiltro = 'all'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Recién registrados ($recientesCount)'),
                    selected: _clientesFiltro == 'recientes',
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: _clientesFiltro == 'recientes' ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _clientesFiltro = 'recientes'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text('Hoy ($hoyCount)'),
                    selected: _clientesFiltro == 'hoy',
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: _clientesFiltro == 'hoy' ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _clientesFiltro = 'hoy'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Google'),
                    selected: _clientesFiltro == 'google',
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: _clientesFiltro == 'google' ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _clientesFiltro = 'google'),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Sin citas aún'),
                    selected: _clientesFiltro == 'sin_citas',
                    selectedColor: AppTheme.goldPrimary,
                    labelStyle: TextStyle(
                      color: _clientesFiltro == 'sin_citas' ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _clientesFiltro = 'sin_citas'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'No hay clientes registrados para este filtro.',
                      style: TextStyle(color: AppTheme.mutedText),
                    ),
                  )
                : RefreshIndicator(
                    color: AppTheme.goldPrimary,
                    onRefresh: _cargarResumenYCatalogo,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 88),
                      itemCount: filtered.length,
                      itemBuilder: (ctx, idx) {
                        final u = filtered[idx];
                        final tag = u.registradoHoy
                            ? 'HOY'
                            : (u.esReciente ? 'RECIÉN REGISTRADO' : null);
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CcenteAvatar(user: u, radius: 22),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    u.nombreCompleto,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.ivoryText,
                                    ),
                                  ),
                                ),
                                if (tag != null) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.emeraldBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppTheme.emeraldOk.withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Text(
                                      tag,
                                      style: const TextStyle(
                                        color: AppTheme.emeraldOk,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Text(
                              '${u.email} · ${u.telefono.isEmpty ? 'Sin celular' : u.telefono}\n'
                              '${u.metodoRegistro ?? 'APP'} · ${u.sedeNombre != null ? 'Sede ${u.sedeNombre}' : 'Sin sede fija'}'
                              '${u.fechaRegistroLima != null ? ' · Reg: ${u.fechaRegistroLima}' : ''} · Citas: ${u.totalCitas}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Cambiar contraseña',
                                  icon: const Icon(Icons.key_rounded, color: AppTheme.goldLight),
                                  onPressed: () => _abrirCambiarPasswordDialog(u),
                                ),
                                IconButton(
                                  tooltip: 'Editar cliente',
                                  icon: const Icon(Icons.edit_outlined, color: AppTheme.goldLight),
                                  onPressed: () => _abrirUsuarioForm(usuario: u),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipoYSedesTab() {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _equipoSubTabSedes
          ? null
          : FloatingActionButton.extended(
              heroTag: 'fab_usuarios',
              backgroundColor: AppTheme.goldPrimary,
              foregroundColor: AppTheme.bgCharcoal,
              onPressed: () => _abrirUsuarioForm(defaultRol: 'CLIENTE'),
              icon: const Icon(Icons.person_add_rounded),
              label: const Text('Nuevo Usuario'),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('Equipo y Usuarios (${_usuarios.length})'),
                  selected: !_equipoSubTabSedes,
                  selectedColor: AppTheme.goldPrimary,
                  labelStyle: TextStyle(
                    color: !_equipoSubTabSedes ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _equipoSubTabSedes = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text('Sedes (${_sedes.length})'),
                  selected: _equipoSubTabSedes,
                  selectedColor: AppTheme.goldPrimary,
                  labelStyle: TextStyle(
                    color: _equipoSubTabSedes ? AppTheme.bgCharcoal : AppTheme.ivoryText,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _equipoSubTabSedes = true),
                ),
              ],
            ),
          ),
          Expanded(
            child: _equipoSubTabSedes
                ? ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                    itemCount: _sedes.length,
                    itemBuilder: (ctx, idx) {
                      final s = _sedes[idx];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppTheme.surfaceElevated,
                            child: Icon(Icons.location_on_outlined, color: AppTheme.goldLight),
                          ),
                          title: Text(
                            'Sede ${s.nombre}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${s.direccion ?? '-'}\n${s.telefono?.isNotEmpty == true ? s.telefono : 'Sin teléfono'} · ${s.activo ? 'Activa' : 'Inactiva'}',
                            style: const TextStyle(color: AppTheme.mutedText),
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            icon: const Icon(Icons.edit_outlined, color: AppTheme.goldLight),
                            onPressed: () => _abrirSedeForm(s),
                          ),
                        ),
                      );
                    },
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = ResponsiveLayout.gridColumns(
                        context,
                        mobile: 1,
                        tablet: 2,
                        desktop: 3,
                      );
                      if (cols == 1) {
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 88),
                          itemCount: _usuarios.length,
                          itemBuilder: (ctx, idx) => _buildUsuarioCard(_usuarios[idx]),
                        );
                      }
                      return GridView.builder(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 88),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisExtent: 118,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _usuarios.length,
                        itemBuilder: (ctx, idx) => _buildUsuarioCard(_usuarios[idx]),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _abrirCambiarPasswordDialog(Usuario usuario) async {
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('Cambiar Contraseña · ${usuario.rol}'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${usuario.nombreCompleto} (${usuario.email})',
                    style: const TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newPassCtrl,
                    obscureText: true,
                    onChanged: (_) => setLocal(() {}),
                    decoration: const InputDecoration(labelText: 'Nueva contraseña *'),
                  ),
                  const SizedBox(height: 10),
                  PasswordStrengthIndicator(password: newPassCtrl.text),
                  const SizedBox(height: 10),
                  TextField(
                    controller: confirmPassCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Confirmar contraseña *'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                final strength = evaluatePasswordStrength(newPassCtrl.text);
                if (!strength.meetsStandards) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Seguridad ${strength.label}: cumple los 5 estándares de seguridad.',
                      ),
                      backgroundColor: AppTheme.crimsonErr,
                    ),
                  );
                  return;
                }
                if (newPassCtrl.text != confirmPassCtrl.text) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('La contraseña y su confirmación no coinciden.'),
                      backgroundColor: AppTheme.crimsonErr,
                    ),
                  );
                  return;
                }
                try {
                  await AdminService.cambiarPasswordUsuario(
                    id: usuario.id,
                    newPassword: newPassCtrl.text,
                    confirmPassword: confirmPassCtrl.text,
                  );
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
                    );
                  }
                }
              },
              child: const Text('Actualizar Contraseña'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Contraseña actualizada para ${usuario.nombreCompleto}.'),
          backgroundColor: AppTheme.emeraldOk,
        ),
      );
    }
  }

  Widget _buildUsuarioCard(Usuario u) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CcenteAvatar(user: u, radius: 22),
        title: Text(
          u.nombreCompleto,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ivoryText),
        ),
        subtitle: Text(
          '${u.rol}${u.sedeNombre != null ? ' · Sede ${u.sedeNombre}' : ''}\n${u.email}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppTheme.mutedText),
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Cambiar contraseña',
              icon: const Icon(Icons.key_rounded, color: AppTheme.goldLight),
              onPressed: () => _abrirCambiarPasswordDialog(u),
            ),
            IconButton(
              tooltip: 'Editar usuario',
              icon: const Icon(Icons.edit_outlined, color: AppTheme.goldLight),
              onPressed: () => _abrirUsuarioForm(usuario: u),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class _KpiPill extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;

  const _KpiPill({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? AppTheme.amberWarn.withValues(alpha: 0.2) : AppTheme.cardDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? AppTheme.amberWarn : AppTheme.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.mutedText,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight ? AppTheme.amberWarn : AppTheme.goldLight,
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
