import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../widgets/ccente_brand.dart';
import 'cliente_home_screen.dart';
import 'login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
    _progress = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _enterAsGuest() {
    AuthService.logout();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const ClienteHomeScreen()),
    );
  }

  void _goToLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgCharcoal,
      body: SafeArea(
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.15),
              radius: 1.0,
              colors: [
                Color(0xFF221C11),
                AppTheme.bgCharcoal,
              ],
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 36,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Pill superior
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppTheme.borderSubtle),
                            ),
                            child: const Text(
                              'HUANCAYO · PERÚ · ALTA PELUQUERÍA',
                              style: TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                              ),
                            ),
                          ),

                          const SizedBox(height: 28),

                          // Centro: Marco dorado CCENTE Salon Spa + ATELIER · HUANCAYO + chips
                          Column(
                            children: [
                              const CcenteLogoFrame(scale: 1.05),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.goldPrimary,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  'ATELIER · HUANCAYO',
                                  style: TextStyle(
                                    color: AppTheme.bgCharcoal,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.3,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              const Text(
                                'Especialistas en Alisados de Seda y Cuidado\nCapilar Orgánico Personalizado',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.ivoryText,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 8,
                                runSpacing: 8,
                                children: const [
                                  _SplashTag('0% Formol'),
                                  _SplashTag('Bio-Cauterización', hasLeaf: true),
                                  _SplashTag('Alta Gama'),
                                ],
                              ),
                            ],
                          ),

                          const SizedBox(height: 36),

                          // Parte inferior: Botón dorado + progreso + sedes
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.goldPrimary.withValues(alpha: 0.28),
                                      blurRadius: 22,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: _enterAsGuest,
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Ingresar a CCente Spa',
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                      Icon(Icons.arrow_forward_rounded, size: 19),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _goToLogin,
                                child: const Text(
                                  'Acceso Equipo / Iniciar Sesión',
                                  style: TextStyle(
                                    color: AppTheme.goldLight,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              AnimatedBuilder(
                                animation: _progress,
                                builder: (context, _) {
                                  final pct = (_progress.value * 100).round();
                                  return Column(
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: const BoxDecoration(
                                              color: AppTheme.goldPrimary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Expanded(
                                            child: Text(
                                              'Bienvenida a tu santuario capilar.',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: AppTheme.mutedText,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            '$pct%',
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
                                        borderRadius: BorderRadius.circular(10),
                                        child: LinearProgressIndicator(
                                          value: _progress.value,
                                          minHeight: 3.5,
                                          backgroundColor: AppTheme.surfaceElevated,
                                          valueColor: const AlwaysStoppedAnimation(
                                            AppTheme.goldPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'SEDES: JR. AREQUIPA 313 · EL TAMBO',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.mutedText,
                                  fontSize: 10.5,
                                  letterSpacing: 0.9,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'CCente APK v2.4.0 · Sistema Oficial de Citas & Diagnóstico',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppTheme.mutedText.withValues(alpha: 0.7),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SplashTag extends StatelessWidget {
  final String text;
  final bool hasLeaf;
  const _SplashTag(this.text, {this.hasLeaf = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (hasLeaf) ...[
            const Icon(Icons.eco_rounded, size: 13, color: AppTheme.goldLight),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: const TextStyle(
              color: AppTheme.ivoryText,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
