import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/usuario_model.dart';
import '../services/auth_service.dart';
import '../widgets/ccente_brand.dart';
import 'cliente_home_screen.dart';
import 'register_screen.dart';
import 'role_router.dart';

class LoginScreen extends StatefulWidget {
  final bool returnOnAuthSuccess;
  final String? pendingSummary;
  final bool isWeb;

  const LoginScreen({
    super.key,
    this.returnOnAuthSuccess = false,
    this.pendingSummary,
    this.isWeb = kIsWeb,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _dniCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  String _selectedProfile = 'Clienta';
  bool _loading = false;
  bool _obscure = true;

  List<({String label, IconData icon, String email})> get _profiles {
    final base = [
      (label: 'Clienta', icon: Icons.person_outline_rounded, email: 'cliente@ccentesalon.com'),
      (label: 'Estilista', icon: Icons.content_cut_rounded, email: 'sandra@ccentesalon.com'),
      (label: 'Asistente', icon: Icons.edit_calendar_rounded, email: 'asistente@ccentesalon.com'),
    ];
    if (widget.isWeb) {
      base.add((label: 'Admin', icon: Icons.shield_outlined, email: 'admin@ccentesalon.com'));
    }
    return base;
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _dniCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String get _profileBannerText {
    switch (_selectedProfile) {
      case 'Estilista':
        return 'Estilista Especialista';
      case 'Asistente':
        return 'Recepción & Agenda Global';
      case 'Admin':
        return 'Administración Atelier';
      case 'Clienta':
      default:
        return 'Clienta VIP';
    }
  }

  void _selectProfile(String label, String demoEmail) {
    setState(() => _selectedProfile = label);
    _identifierCtrl.text = demoEmail;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final user = await AuthService.login(
        identifier: _identifierCtrl.text,
        dni: _dniCtrl.text,
        password: _passCtrl.text,
        isWeb: widget.isWeb,
      );
      if (!mounted) return;
      if (widget.returnOnAuthSuccess && user.rol == 'CLIENTE') {
        Navigator.of(context).pop(true);
        return;
      }
      navigateByRole(context, user, isWeb: widget.isWeb);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppTheme.crimsonErr,
        ),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_selectedProfile != 'Clienta') return;

    setState(() => _loading = true);
    try {
      final user = await AuthService.signInWithNativeGoogle();
      if (!mounted) return;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selección de cuenta Google cancelada.')),
        );
        return;
      }

      Usuario effectiveUser = user;
      final digits = user.telefono.replaceAll(RegExp(r'\D'), '');
      final needsPhone = digits.length < 9 || RegExp(r'^0+$').hasMatch(digits);
      final needsDni = !AuthService.isValidDni(user.dni);
      if (needsPhone || needsDni) {
        final updated = await _promptContactForGoogleUser(
          user,
          needsPhone: needsPhone,
          needsDni: needsDni,
        );
        if (!mounted) return;
        if (updated != null) {
          effectiveUser = updated;
        }
      }

      if (widget.returnOnAuthSuccess && effectiveUser.rol == 'CLIENTE') {
        Navigator.of(context).pop(true);
        return;
      }
      navigateByRole(context, effectiveUser, isWeb: widget.isWeb);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Usuario?> _promptContactForGoogleUser(
    Usuario user, {
    required bool needsPhone,
    required bool needsDni,
  }) async {
    final phoneCtrl = TextEditingController(
      text: user.telefono == '000000000' ? '' : user.telefono,
    );
    final dniCtrl = TextEditingController(text: user.dni);
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<Usuario>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('Completa tus datos obligatorios'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tu DNI y número de celular son obligatorios para identificar tu cuenta y confirmar tus citas.',
                    style: TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                  ),
                  if (needsDni) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: dniCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                      decoration: const InputDecoration(
                        labelText: 'Número de DNI *',
                        hintText: '8 dígitos (Ej. 71234567)',
                        counterText: '',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => !AuthService.isValidDni(v ?? '')
                          ? 'Ingresa tu DNI válido (8 dígitos)'
                          : null,
                    ),
                  ],
                  if (needsPhone) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Celular / WhatsApp *',
                        hintText: 'Ej. 964123456',
                        prefixIcon: Icon(Icons.phone_android_rounded),
                      ),
                      validator: (v) {
                        final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        if (d.length < 9 || RegExp(r'^0+$').hasMatch(d)) {
                          return 'Ingresa un celular válido (mín. 9 dígitos)';
                        }
                        return null;
                      },
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        setLocal(() => saving = true);
                        try {
                          final digits = phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
                          final updated = await AuthService.updateProfile(
                            nombreCompleto: user.nombreCompleto,
                            dni: needsDni ? dniCtrl.text : user.dni,
                            telefono: needsPhone ? digits : user.telefono,
                            sedeId: user.sedeId,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop(updated);
                        } catch (err) {
                          setLocal(() => saving = false);
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                content: Text(err.toString()),
                                backgroundColor: AppTheme.crimsonErr,
                              ),
                            );
                          }
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar datos'),
              ),
            ],
          ),
        );
      },
    );
    phoneCtrl.dispose();
    dniCtrl.dispose();
    return result;
  }

  void _exploreAsGuest() {
    AuthService.logout();
    if (widget.returnOnAuthSuccess && Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ClienteHomeScreen()),
      (route) => false,
    );
  }

  Future<void> _showApiConfigDialog() async {
    final ctrl = TextEditingController(text: ApiConfig.baseUrl);
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configurar URL del Servidor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Usa localhost:3000 en Web/Windows o 10.0.2.2:3000 en Emulador Android.',
              style: TextStyle(fontSize: 12.5, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              decoration: const InputDecoration(labelText: 'Base URL'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Guardar')),
        ],
      ),
    );
    if (saved != null && saved.trim().isNotEmpty) {
      setState(() => ApiConfig.customBaseUrl = saved.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgCharcoal,
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.7),
              radius: 1.0,
              colors: [Color(0xFF1F1910), AppTheme.bgCharcoal],
            ),
          ),
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (Navigator.of(context).canPop())
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: AppTheme.goldLight, size: 19),
                          )
                        else
                          const SizedBox(width: 40),
                        const Spacer(),
                        IconButton(
                          onPressed: _showApiConfigDialog,
                          tooltip: 'API: ${ApiConfig.baseUrl}',
                          icon: const Icon(Icons.settings_ethernet_rounded,
                              color: AppTheme.mutedText, size: 20),
                        ),
                      ],
                    ),
                    const Center(child: CcenteLogoFrame(scale: 0.76)),
                    const SizedBox(height: 8),
                    const Text(
                      'Especialistas en Alisados & Cuidado Capilar',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.mutedText, fontSize: 12.5),
                    ),
                    if (widget.pendingSummary != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.goldPrimary.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bookmark_added_rounded,
                                color: AppTheme.goldLight, size: 18),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                widget.pendingSummary!,
                                style: const TextStyle(
                                  color: AppTheme.goldLight,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Cabecera selector de perfil
                    const Row(
                      children: [
                        Text(
                          'SELECCIONA TU PERFIL',
                          style: TextStyle(
                            color: AppTheme.mutedText,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        Spacer(),
                        Icon(Icons.verified_user_outlined,
                            size: 13, color: AppTheme.goldLight),
                        SizedBox(width: 4),
                        Text(
                          'Acceso Seguro',
                          style: TextStyle(
                            color: AppTheme.goldLight,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Selector de 4 perfiles estilo pestaña dorada
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: _profiles.map((p) {
                          final selected = _selectedProfile == p.label;
                          return Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => _selectProfile(p.label, p.email),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  gradient: selected
                                      ? const LinearGradient(
                                          colors: [AppTheme.goldLight, AppTheme.goldPrimary],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        )
                                      : null,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      p.icon,
                                      size: 18,
                                      color: selected ? AppTheme.bgCharcoal : AppTheme.mutedText,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      p.label,
                                      style: TextStyle(
                                        color: selected ? AppTheme.bgCharcoal : AppTheme.mutedText,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Card principal de login
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Correo electrónico o Celular',
                              style: TextStyle(
                                color: AppTheme.ivoryText,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _identifierCtrl,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                hintText: 'ejemplo@ccente.pe o 954 123 456',
                                prefixIcon: Icon(Icons.alternate_email_rounded),
                              ),
                              validator: (v) =>
                                  v == null || v.trim().isEmpty ? 'Ingresa tu correo o celular' : null,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Número de DNI *',
                              style: TextStyle(
                                color: AppTheme.ivoryText,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _dniCtrl,
                              keyboardType: TextInputType.number,
                              maxLength: 8,
                              decoration: const InputDecoration(
                                hintText: '8 dígitos (Ej. 71234567)',
                                counterText: '',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              validator: (v) => !AuthService.isValidDni(v ?? '')
                                  ? 'Ingresa un número de DNI válido (8 dígitos)'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                const Text(
                                  'Contraseña',
                                  style: TextStyle(
                                    color: AppTheme.ivoryText,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Contacta con recepción para restablecer tu clave.'),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    '¿Olvidaste tu contraseña?',
                                    style: TextStyle(
                                      color: AppTheme.goldLight,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            TextFormField(
                              controller: _passCtrl,
                              obscureText: _obscure,
                              decoration: InputDecoration(
                                hintText: '••••••••••••',
                                prefixIcon: const Icon(Icons.lock_outline_rounded),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                    color: AppTheme.mutedText,
                                  ),
                                  onPressed: () => setState(() => _obscure = !_obscure),
                                ),
                              ),
                              validator: (v) =>
                                  v == null || v.isEmpty ? 'Ingresa tu contraseña' : null,
                            ),
                            const SizedBox(height: 14),

                            // Caja informativa del perfil activo
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.borderSubtle),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.favorite_border_rounded,
                                      size: 16, color: AppTheme.goldLight),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: RichText(
                                      text: TextSpan(
                                        style: const TextStyle(
                                            color: AppTheme.mutedText, fontSize: 12),
                                        children: [
                                          const TextSpan(
                                              text: 'Ingresando a tu agenda y beneficios de\n'),
                                          TextSpan(
                                            text: _profileBannerText,
                                            style: const TextStyle(
                                              color: AppTheme.goldLight,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Botón dorado Iniciar Sesión ->
                            Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.goldPrimary.withValues(alpha: 0.25),
                                    blurRadius: 18,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ElevatedButton(
                                onPressed: _loading ? null : _submit,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 15),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                                child: _loading
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.3,
                                          color: AppTheme.bgCharcoal,
                                        ),
                                      )
                                    : const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text('Iniciar Sesión',
                                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                                          SizedBox(width: 8),
                                          Icon(Icons.arrow_forward_rounded, size: 18),
                                        ],
                                      ),
                              ),
                            ),
                            if (_selectedProfile == 'Clienta') ...[
                              const SizedBox(height: 16),
                              // O CONTINÚA CON
                              const Row(
                                children: [
                                  Expanded(child: Divider()),
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 10),
                                    child: Text(
                                      'EXCLUSIVO CLIENTAS',
                                      style: TextStyle(
                                        color: AppTheme.mutedText,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: Divider()),
                                ],
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _loading ? null : _continueWithGoogle,
                                icon: const Text(
                                  'G',
                                  style: TextStyle(
                                    color: Color(0xFF4285F4),
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                label: const Text(
                                  'Continuar con Google',
                                  style: TextStyle(color: AppTheme.ivoryText),
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 14),
                              Text(
                                _selectedProfile == 'Admin'
                                    ? 'Acceso administrativo exclusivo para versión web con credenciales.'
                                    : 'Estilistas y Asistentes ingresan únicamente con sus credenciales asignadas.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppTheme.mutedText,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (_selectedProfile == 'Clienta') ...[
                      // ¿Aún no tienes cuenta? Regístrate aquí
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            '¿Aún no tienes cuenta? ',
                            style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
                          ),
                          GestureDetector(
                            onTap: _loading
                                ? null
                                : () async {
                                    final navigator = Navigator.of(context);
                                    final ok = await navigator.push<bool>(
                                      MaterialPageRoute(
                                        builder: (_) => RegisterScreen(
                                          returnOnAuthSuccess: widget.returnOnAuthSuccess,
                                        ),
                                      ),
                                    );
                                    if (ok == true && widget.returnOnAuthSuccess && mounted) {
                                      navigator.pop(true);
                                    }
                                  },
                            child: const Text(
                              'Regístrate aquí',
                              style: TextStyle(
                                color: AppTheme.goldLight,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.underline,
                                decorationColor: AppTheme.goldLight,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Botón Explorar cartelera como invitada
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _exploreAsGuest,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        side: BorderSide(color: AppTheme.goldPrimary.withValues(alpha: 0.4)),
                        backgroundColor: AppTheme.cardDark,
                      ),
                      icon: const Icon(Icons.auto_awesome_outlined,
                          size: 17, color: AppTheme.goldLight),
                      label: const Text(
                        'Explorar cartelera como invitada',
                        style: TextStyle(color: AppTheme.goldLight, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Bioseguridad & 100% Orgánico
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppTheme.goldPrimary.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.verified_user_outlined,
                                color: AppTheme.goldLight, size: 20),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bioseguridad & 100% Orgánico',
                                  style: TextStyle(
                                    color: AppTheme.ivoryText,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Protocolos certificados y fórmulas sin formol en Huancayo.',
                                  style: TextStyle(
                                    color: AppTheme.mutedText,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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
