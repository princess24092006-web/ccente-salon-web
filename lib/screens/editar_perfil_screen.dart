import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/usuario_model.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';
import '../widgets/password_strength_indicator.dart';
import '../widgets/responsive_layout.dart';
import 'role_router.dart';

class EditarPerfilScreen extends StatefulWidget {
  const EditarPerfilScreen({super.key});

  @override
  State<EditarPerfilScreen> createState() => _EditarPerfilScreenState();
}

class _EditarPerfilScreenState extends State<EditarPerfilScreen> {
  static const Color _obsidianBg = AppTheme.bgCharcoal;
  static const Color _metallicGold = AppTheme.goldPrimary;

  final _formKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nombreCtrl;
  late final TextEditingController _dniCtrl;
  late final TextEditingController _telefonoCtrl;
  final _curPassCtrl = TextEditingController();
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  List<Sede> _sedes = [];
  int? _sedeId;
  Uint8List? _previewBytes;
  String? _pickedFilename;
  bool _saving = false;
  bool _savingPassword = false;
  bool _obscurePasswords = true;

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser;
    _nombreCtrl = TextEditingController(text: user?.nombreCompleto ?? '');
    _dniCtrl = TextEditingController(text: user?.dni ?? '');
    _telefonoCtrl = TextEditingController(
      text: (user?.telefono == '000000000') ? '' : (user?.telefono ?? ''),
    );
    _sedeId = user?.sedeId;
    if (user?.isCliente == true) {
      _loadSedes();
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _dniCtrl.dispose();
    _telefonoCtrl.dispose();
    _curPassCtrl.dispose();
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSedes() async {
    try {
      final sedes = await CatalogoService.getSedes();
      if (!mounted) return;
      setState(() {
        _sedes = sedes;
        if (_sedeId == null && sedes.isNotEmpty) {
          _sedeId = sedes.first.id;
        }
      });
    } catch (_) {}
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _previewBytes = bytes;
        _pickedFilename = file.name.isNotEmpty ? file.name : 'avatar.jpg';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo seleccionar la imagen: $e'),
          backgroundColor: AppTheme.crimsonErr,
        ),
      );
    }
  }

  void _mostrarSelectorFuenteImagen() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.cardDark,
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
                'Cambiar foto de perfil',
                style: TextStyle(
                  color: AppTheme.ivoryText,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: _metallicGold),
                title: const Text('Elegir de galería'),
                subtitle: const Text('JPG, JPEG, PNG o WEBP'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: _metallicGold),
                title: const Text('Tomar foto con cámara'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _guardarCambios() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      await AuthService.updateProfile(
        nombreCompleto: _nombreCtrl.text,
        dni: _dniCtrl.text,
        telefono: _telefonoCtrl.text,
        sedeId: _sedeId,
        avatarBytes: _previewBytes,
        avatarFilename: _pickedFilename,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil actualizado correctamente.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.crimsonErr,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cambiarContrasena() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    final newPass = _newPassCtrl.text;
    final strength = evaluatePasswordStrength(newPass);
    if (!strength.meetsStandards) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Seguridad ${strength.label}: cumple los 5 estándares para guardar la contraseña.',
          ),
          backgroundColor: AppTheme.crimsonErr,
        ),
      );
      return;
    }

    setState(() => _savingPassword = true);
    try {
      final msg = await AuthService.changePassword(
        currentPassword: _curPassCtrl.text,
        newPassword: newPass,
        confirmPassword: _confirmPassCtrl.text,
      );
      if (!mounted) return;
      _curPassCtrl.clear();
      _newPassCtrl.clear();
      _confirmPassCtrl.clear();
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppTheme.emeraldOk),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    if (!kIsWeb && user?.isAdmin == true) {
      return const AdminWebOnlyScreen();
    }
    if (user == null) {
      return Scaffold(
        backgroundColor: _obsidianBg,
        appBar: AppBar(title: const Text('Editar Perfil')),
        body: const Center(child: Text('Inicia sesión para editar tu perfil.')),
      );
    }

    final existingAvatarUrl = ApiConfig.resolveMediaUrl(user.avatarUrl);
    final initial = user.primerNombre.isNotEmpty
        ? user.primerNombre.substring(0, 1).toUpperCase()
        : 'C';

    return Scaffold(
      backgroundColor: _obsidianBg,
      appBar: AppBar(
        backgroundColor: _obsidianBg,
        title: const Text('Editar Perfil'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              ResponsiveContentFrame(
                maxWidth: 520,
                child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _metallicGold.withValues(alpha: 0.35)),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          GestureDetector(
                            onTap: _saving ? null : _mostrarSelectorFuenteImagen,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 108,
                                  height: 108,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppTheme.surfaceElevated,
                                    border: Border.all(color: _metallicGold, width: 2),
                                  ),
                                  child: ClipOval(
                                    child: _previewBytes != null
                                        ? Image.memory(
                                            _previewBytes!,
                                            width: 108,
                                            height: 108,
                                            fit: BoxFit.cover,
                                          )
                                        : existingAvatarUrl != null
                                            ? Image.network(
                                                existingAvatarUrl,
                                                width: 108,
                                                height: 108,
                                                fit: BoxFit.cover,
                                                errorBuilder: (_, _, _) => Center(
                                                  child: Text(
                                                    initial,
                                                    style: const TextStyle(
                                                      color: _metallicGold,
                                                      fontSize: 36,
                                                      fontWeight: FontWeight.w900,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            : Center(
                                                child: Text(
                                                  initial,
                                                  style: const TextStyle(
                                                    color: _metallicGold,
                                                    fontSize: 36,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              ),
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: _metallicGold,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: _obsidianBg, width: 2),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      size: 18,
                                      color: _obsidianBg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(
                            onPressed: _saving ? null : _mostrarSelectorFuenteImagen,
                            icon: const Icon(Icons.photo_camera_outlined,
                                size: 17, color: _metallicGold),
                            label: Text(
                              _previewBytes != null
                                  ? 'Nueva foto lista para guardar'
                                  : 'Cambiar foto de perfil',
                              style: const TextStyle(
                                color: _metallicGold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: Text(
                              '${user.rol}${user.sedeNombre != null ? ' · Sede ${user.sedeNombre}' : ''}',
                              style: const TextStyle(
                                color: _metallicGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo *',
                        prefixIcon: Icon(Icons.person_outline_rounded, color: _metallicGold),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().length < 2) {
                          return 'Ingresa tu nombre completo (mín. 2 caracteres)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dniCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                      decoration: const InputDecoration(
                        labelText: 'Número de DNI *',
                        hintText: '8 dígitos (Ej. 71234567)',
                        counterText: '',
                        prefixIcon: Icon(Icons.badge_outlined, color: _metallicGold),
                      ),
                      validator: (v) {
                        if (!AuthService.isValidDni(v ?? '')) {
                          return 'Ingresa tu número de DNI válido (8 dígitos)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _telefonoCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Celular / WhatsApp',
                        prefixIcon: Icon(Icons.phone_android_rounded, color: _metallicGold),
                      ),
                      validator: (v) {
                        final trimmed = v?.trim() ?? '';
                        if (trimmed.isNotEmpty && trimmed.length < 6) {
                          return 'Ingresa un número válido (mín. 6 dígitos)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: user.email,
                      enabled: false,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico (solo lectura)',
                        prefixIcon: Icon(Icons.email_outlined, color: AppTheme.mutedText),
                      ),
                    ),
                    if (user.isCliente && _sedes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _sedes.any((s) => s.id == _sedeId)
                            ? _sedeId
                            : _sedes.first.id,
                        decoration: const InputDecoration(
                          labelText: 'Sede preferida',
                          prefixIcon: Icon(Icons.location_on_outlined, color: _metallicGold),
                        ),
                        items: _sedes
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text('Sede ${s.nombre}'),
                                ))
                            .toList(),
                        onChanged: _saving ? null : (v) => setState(() => _sedeId = v),
                      ),
                    ],
                    const SizedBox(height: 22),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _guardarCambios,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _metallicGold,
                        foregroundColor: _obsidianBg,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: _saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: _obsidianBg,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        _saving ? 'Guardando...' : 'Guardar Cambios',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          ResponsiveContentFrame(
            maxWidth: 520,
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _metallicGold.withValues(alpha: 0.35)),
              ),
              child: Form(
                key: _passwordFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.lock_outline_rounded, color: _metallicGold, size: 20),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Cambio de Contraseña',
                            style: TextStyle(
                              color: AppTheme.ivoryText,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: _obscurePasswords ? 'Mostrar' : 'Ocultar',
                          onPressed: () =>
                              setState(() => _obscurePasswords = !_obscurePasswords),
                          icon: Icon(
                            _obscurePasswords
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: AppTheme.mutedText,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _curPassCtrl,
                      obscureText: _obscurePasswords,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña actual',
                        prefixIcon: Icon(Icons.key_outlined, color: _metallicGold),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _newPassCtrl,
                      obscureText: _obscurePasswords,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nueva contraseña *',
                        prefixIcon: Icon(Icons.password_rounded, color: _metallicGold),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return 'Ingresa tu nueva contraseña';
                        }
                        if (!evaluatePasswordStrength(v).meetsStandards) {
                          return 'Debe cumplir los 5 estándares de seguridad';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    PasswordStrengthIndicator(password: _newPassCtrl.text),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _confirmPassCtrl,
                      obscureText: _obscurePasswords,
                      decoration: const InputDecoration(
                        labelText: 'Confirmar nueva contraseña *',
                        prefixIcon: Icon(Icons.verified_user_outlined, color: _metallicGold),
                      ),
                      validator: (v) {
                        if (v != _newPassCtrl.text) {
                          return 'Las contraseñas no coinciden';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _savingPassword ? null : _cambiarContrasena,
                      icon: _savingPassword
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.security_update_good_rounded),
                      label: Text(
                        _savingPassword ? 'Actualizando...' : 'Actualizar Contraseña',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
            ],
          ),
        ),
      ),
    );
  }
}
