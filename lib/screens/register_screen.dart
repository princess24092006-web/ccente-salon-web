import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/usuario_model.dart';
import '../services/auth_service.dart';
import '../services/catalogo_service.dart';
import '../widgets/password_strength_indicator.dart';
import 'role_router.dart';

class RegisterScreen extends StatefulWidget {
  final bool returnOnAuthSuccess;

  const RegisterScreen({super.key, this.returnOnAuthSuccess = false});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _dniCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  List<Sede> _sedes = [];
  int? _sedeId;
  bool _loading = false;
  bool _obscurePass = true;
  bool _checkingEmail = false;
  EmailCheckResult? _emailCheck;
  String? _emailCheckError;
  Timer? _emailDebounce;

  @override
  void initState() {
    super.initState();
    _loadSedes();
  }

  @override
  void dispose() {
    _emailDebounce?.cancel();
    _nombreCtrl.dispose();
    _dniCtrl.dispose();
    _emailCtrl.dispose();
    _telefonoCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String _phoneDigits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  bool _isValidPhone(String raw) {
    final d = _phoneDigits(raw);
    if (d.length < 9 || d.length > 15) return false;
    return !RegExp(r'^0+$').hasMatch(d);
  }

  void _onEmailChanged(String value) {
    _emailDebounce?.cancel();
    final trimmed = value.trim();
    if (!trimmed.contains('@') || !trimmed.contains('.')) {
      if (_emailCheck != null || _emailCheckError != null) {
        setState(() {
          _emailCheck = null;
          _emailCheckError = null;
        });
      }
      return;
    }
    _emailDebounce = Timer(const Duration(milliseconds: 550), () {
      _verifyEmailWithServer(silent: true);
    });
  }

  Future<void> _verifyEmailWithServer({bool silent = false}) async {
    final email = _emailCtrl.text.trim();
    if (!email.contains('@')) return;
    setState(() {
      _checkingEmail = true;
      _emailCheckError = null;
    });
    try {
      final result = await AuthService.checkEmail(email);
      if (!mounted) return;
      setState(() => _emailCheck = result);
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() => _emailCheckError = e.toString());
      }
    } finally {
      if (mounted) setState(() => _checkingEmail = false);
    }
  }

  Future<void> _registerWithGoogle() async {
    setState(() => _loading = true);
    try {
      final user = await AuthService.signInWithNativeGoogle(sedeId: _sedeId);
      if (!mounted) return;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Selección de cuenta Google cancelada.')),
        );
        return;
      }
      final digits = _phoneDigits(user.telefono);
      final needsPhone = digits.length < 9 || RegExp(r'^0+$').hasMatch(digits);
      final needsDni = !AuthService.isValidDni(user.dni);
      if (needsPhone || needsDni) {
        final typedPhone = _telefonoCtrl.text.trim();
        final typedDni = _dniCtrl.text.trim();
        final hasTypedPhone = !needsPhone || _isValidPhone(typedPhone);
        final hasTypedDni = !needsDni || AuthService.isValidDni(typedDni);
        if (hasTypedPhone && hasTypedDni) {
          await AuthService.updateProfile(
            nombreCompleto: user.nombreCompleto,
            dni: needsDni ? typedDni : user.dni,
            telefono: needsPhone ? _phoneDigits(typedPhone) : user.telefono,
            sedeId: _sedeId ?? user.sedeId,
          );
        } else {
          final updated = await _promptContactAfterGoogle(
            user,
            needsPhone: needsPhone,
            needsDni: needsDni,
          );
          if (!mounted) return;
          if (updated == null) return;
        }
      }
      if (!mounted) return;
      if (widget.returnOnAuthSuccess) {
        Navigator.of(context).pop(true);
        return;
      }
      navigateByRole(context, AuthService.currentUser ?? user);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Usuario?> _promptContactAfterGoogle(
    Usuario user, {
    required bool needsPhone,
    required bool needsDni,
  }) async {
    final phoneCtrl = TextEditingController(
      text: user.telefono == '000000000'
          ? _telefonoCtrl.text.trim()
          : user.telefono,
    );
    final dniCtrl = TextEditingController(
      text: user.dni.isNotEmpty ? user.dni : _dniCtrl.text.trim(),
    );
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<Usuario>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        bool saving = false;
        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('Completa tu DNI y celular'),
            content: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tu DNI y número de celular son obligatorios para completar tu registro y confirmar tus citas.',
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
                          ? 'Ingresa un DNI válido (8 dígitos)'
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
                      validator: (v) =>
                          v == null || !_isValidPhone(v) ? 'Ingresa un celular válido (mín. 9 dígitos)' : null,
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
                          final u = await AuthService.updateProfile(
                            nombreCompleto: user.nombreCompleto,
                            dni: needsDni ? dniCtrl.text : user.dni,
                            telefono: needsPhone ? _phoneDigits(phoneCtrl.text) : user.telefono,
                            sedeId: _sedeId ?? user.sedeId,
                          );
                          if (ctx.mounted) Navigator.of(ctx).pop(u);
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
    return saved;
  }

  Future<void> _loadSedes() async {
    try {
      final sedes = await CatalogoService.getSedes();
      if (!mounted) return;
      setState(() {
        _sedes = sedes;
        if (sedes.isNotEmpty) _sedeId = sedes.first.id;
      });
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final strength = evaluatePasswordStrength(_passCtrl.text);
    if (!strength.meetsStandards) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Seguridad ${strength.label}: tu contraseña debe cumplir los 5 requisitos para seguridad Alta.',
          ),
          backgroundColor: AppTheme.crimsonErr,
        ),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final user = await AuthService.register(
        nombreCompleto: _nombreCtrl.text,
        dni: _dniCtrl.text,
        email: _emailCtrl.text,
        telefono: _phoneDigits(_telefonoCtrl.text),
        password: _passCtrl.text,
        sedeId: _sedeId,
      );
      if (!mounted) return;
      if (widget.returnOnAuthSuccess) {
        Navigator.of(context).pop(true);
        return;
      }
      navigateByRole(context, user);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.crimsonErr),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear Cuenta Clienta')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppTheme.cardDark,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppTheme.borderSubtle),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Únete a CCente Salon Spa',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.ivoryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Reserva tus tratamientos en Sede Centro o Sede El Tambo.',
                      style: TextStyle(color: AppTheme.mutedText, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    TextFormField(
                      controller: _nombreCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo *',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Ingresa tu nombre completo' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dniCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 8,
                      decoration: const InputDecoration(
                        labelText: 'Número de DNI * (obligatorio)',
                        hintText: '8 dígitos (Ej. 71234567)',
                        counterText: '',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => !AuthService.isValidDni(v ?? '')
                          ? 'Ingresa un número de DNI válido (8 dígitos)'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _telefonoCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Celular / WhatsApp * (obligatorio)',
                        hintText: 'Ej. 964123456',
                        helperText: 'Lo usamos para confirmaciones y alertas de tus citas.',
                        prefixIcon: Icon(Icons.phone_android_rounded),
                      ),
                      validator: (v) => v == null || !_isValidPhone(v)
                          ? 'Ingresa un celular válido (mínimo 9 dígitos)'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: _onEmailChanged,
                      decoration: InputDecoration(
                        labelText: 'Correo electrónico *',
                        hintText: 'tucorreo@gmail.com',
                        prefixIcon: const Icon(Icons.email_outlined),
                        suffixIcon: IconButton(
                          tooltip: 'Verificar correo y Google',
                          onPressed: _checkingEmail ? null : () => _verifyEmailWithServer(),
                          icon: _checkingEmail
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.verified_user_outlined),
                        ),
                      ),
                      validator: (v) => v == null || !v.contains('@')
                          ? 'Ingresa un correo válido'
                          : null,
                    ),
                    if (_emailCheck != null || _emailCheckError != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _emailCheckError != null ||
                                    (_emailCheck?.exists == true) ||
                                    (_emailCheck?.validFormat == false)
                                ? AppTheme.amberWarn.withValues(alpha: 0.6)
                                : (_emailCheck?.isGoogleDomain == true ||
                                        _emailCheck?.hasGoogleMx == true)
                                    ? AppTheme.emeraldOk.withValues(alpha: 0.5)
                                    : AppTheme.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _emailCheck?.registeredWithGoogle == true
                                  ? Icons.g_mobiledata_rounded
                                  : _emailCheck?.exists == true
                                      ? Icons.info_outline_rounded
                                      : (_emailCheck?.isGoogleDomain == true ||
                                              _emailCheck?.hasGoogleMx == true)
                                          ? Icons.check_circle_outline_rounded
                                          : Icons.mail_outline_rounded,
                              size: 18,
                              color: _emailCheck?.exists == true
                                  ? AppTheme.amberWarn
                                  : (_emailCheck?.isGoogleDomain == true ||
                                          _emailCheck?.hasGoogleMx == true)
                                      ? AppTheme.emeraldOk
                                      : AppTheme.goldLight,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _emailCheckError ?? _emailCheck!.message,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _emailCheck?.exists == true
                                      ? AppTheme.amberWarn
                                      : AppTheme.ivoryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_sedes.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _sedeId,
                        decoration: const InputDecoration(
                          labelText: 'Sede preferida',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        items: _sedes
                            .map((s) => DropdownMenuItem(
                                  value: s.id,
                                  child: Text('Sede ${s.nombre}'),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _sedeId = v),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passCtrl,
                      obscureText: _obscurePass,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Contraseña segura *',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _obscurePass ? 'Mostrar contraseña' : 'Ocultar contraseña',
                          onPressed: () => setState(() => _obscurePass = !_obscurePass),
                          icon: Icon(
                            _obscurePass
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                      validator: (v) {
                        final res = evaluatePasswordStrength(v ?? '');
                        if (!res.meetsStandards) {
                          return 'Seguridad ${res.label}: cumple los 5 estándares de seguridad';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    PasswordStrengthIndicator(password: _passCtrl.text),
                    const SizedBox(height: 22),
                    ElevatedButton(
                      onPressed: _loading ? null : _submit,
                      child: _loading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppTheme.bgCharcoal,
                              ),
                            )
                          : const Text('Crear Cuenta'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _loading ? null : _registerWithGoogle,
                      icon: const Icon(Icons.g_mobiledata_rounded, size: 22),
                      label: const Text('Verificar / Registrarse con Google'),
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
