import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/usuario_model.dart';
import '../services/auth_service.dart';

/// Avatar reutilizable con soporte para imagen remota (avatar_url) y fallback elegante.
class CcenteAvatar extends StatelessWidget {
  final Usuario? user;
  final double radius;
  final VoidCallback? onTap;
  final bool showEditBadge;

  const CcenteAvatar({
    super.key,
    required this.user,
    this.radius = 20,
    this.onTap,
    this.showEditBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final mediaUrl = ApiConfig.resolveMediaUrl(user?.avatarUrl);
    final initial = user != null && user!.primerNombre.isNotEmpty
        ? user!.primerNombre.substring(0, 1).toUpperCase()
        : null;

    Widget avatarContent = CircleAvatar(
      radius: radius,
      backgroundColor: AppTheme.goldPrimary.withValues(alpha: 0.2),
      child: mediaUrl != null
          ? ClipOval(
              child: Image.network(
                mediaUrl,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackChild(initial),
              ),
            )
          : _fallbackChild(initial),
    );

    if (showEditBadge) {
      avatarContent = Stack(
        clipBehavior: Clip.none,
        children: [
          avatarContent,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppTheme.goldPrimary,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.bgCharcoal, width: 1.5),
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 11,
                color: AppTheme.bgCharcoal,
              ),
            ),
          ),
        ],
      );
    }

    if (onTap == null) return avatarContent;
    return InkWell(
      borderRadius: BorderRadius.circular(radius + 6),
      onTap: onTap,
      child: avatarContent,
    );
  }

  Widget _fallbackChild(String? initial) {
    if (initial == null) {
      return Icon(
        Icons.person_outline_rounded,
        size: radius * 0.95,
        color: AppTheme.goldLight,
      );
    }
    return Text(
      initial,
      style: TextStyle(
        color: AppTheme.goldLight,
        fontWeight: FontWeight.w900,
        fontSize: radius * 0.8,
      ),
    );
  }
}

/// Ruta canónica del logo de CCENTE Salon Spa declarado en pubspec.yaml.
const String kCcenteLogoAssetPath = 'assets/images/logo_ccente.png';

/// Emblema cuadrado pequeño reutilizable para cabeceras y barras superiores.
class CcenteBrandEmblem extends StatelessWidget {
  final double size;
  final double borderRadius;

  const CcenteBrandEmblem({
    super.key,
    this.size = 36,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: AppTheme.goldPrimary.withValues(alpha: 0.65)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        kCcenteLogoAssetPath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) {
            return child;
          }
          return _buildLetterFallback();
        },
        errorBuilder: (_, _, _) => _buildLetterFallback(),
      ),
    );
  }

  Widget _buildLetterFallback() {
    return Center(
      child: Text(
        'C',
        style: TextStyle(
          color: AppTheme.goldLight,
          fontWeight: FontWeight.w900,
          fontSize: size * 0.5,
        ),
      ),
    );
  }
}

/// Emblema rectangular con soporte para assets/images/logo_ccente.png y respaldo vectorial dorado.
class CcenteLogoFrame extends StatelessWidget {
  final double scale;

  const CcenteLogoFrame({super.key, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    final width = 228.0 * scale;
    final height = 74.0 * scale;
    return SizedBox(
      width: width,
      height: height + 14 * scale,
      child: Image.asset(
        kCcenteLogoAssetPath,
        width: width,
        height: height + 14 * scale,
        fit: BoxFit.contain,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) {
            return child;
          }
          return _buildVectorFallback(width, height);
        },
        errorBuilder: (_, _, _) => _buildVectorFallback(width, height),
      ),
    );
  }

  Widget _buildVectorFallback(double width, double height) {
    return SizedBox(
      width: width,
      height: height + 14 * scale,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              border: Border.all(
                color: AppTheme.goldPrimary.withValues(alpha: 0.85),
                width: 1.5 * scale,
              ),
              gradient: LinearGradient(
                colors: [
                  AppTheme.bgWarmGlow.withValues(alpha: 0.7),
                  AppTheme.bgCharcoal.withValues(alpha: 0.9),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(bottom: 4 * scale),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          'C',
                          style: TextStyle(
                            color: AppTheme.ivoryText,
                            fontSize: 32 * scale,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3 * scale,
                          ),
                        ),
                        // Perla dorada dentro de la primera C
                        Container(
                          width: 10 * scale,
                          height: 10 * scale,
                          margin: EdgeInsets.only(left: 3 * scale),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              center: Alignment(-0.3, -0.3),
                              colors: [
                                Color(0xFFFFF3C4),
                                AppTheme.goldPrimary,
                                AppTheme.goldDark,
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.goldPrimary.withValues(alpha: 0.65),
                                blurRadius: 8 * scale,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'CENTE',
                      style: TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 32 * scale,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 3 * scale,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // "Salon Spa" en cursiva dorada sobre el borde inferior derecho
          Positioned(
            bottom: 0,
            right: 16 * scale,
            child: Container(
              color: AppTheme.bgCharcoal,
              padding: EdgeInsets.symmetric(horizontal: 8 * scale),
              child: Text(
                'Salon Spa',
                style: TextStyle(
                  color: AppTheme.goldLight,
                  fontSize: 16 * scale,
                  fontStyle: FontStyle.italic,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Barra superior consistente en Cartelera, Reserva y Agenda:
/// Mini logo CCENTE + "CCENTE SPA · Huancayo Sede Real" + Pill "SEDE v" + Avatar
class CcenteTopHeader extends StatelessWidget {
  final String subtitle;
  final String? sedeNombre;
  final List<Sede> sedes;
  final ValueChanged<Sede>? onSelectSede;
  final VoidCallback? onAvatarTap;

  const CcenteTopHeader({
    super.key,
    this.subtitle = 'Huancayo Sede Real',
    this.sedeNombre,
    this.sedes = const [],
    this.onSelectSede,
    this.onAvatarTap,
  });

  Widget _fallbackCompactHeaderBrand() {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CcenteBrandEmblem(size: 36, borderRadius: 10),
        SizedBox(width: 8),
        Text(
          'CCENTE',
          style: TextStyle(
            color: AppTheme.ivoryText,
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppTheme.bgCharcoal,
        border: Border(bottom: BorderSide(color: AppTheme.borderSubtle, width: 0.8)),
      ),
      child: Row(
        children: [
          Image.asset(
            kCcenteLogoAssetPath,
            height: 36,
            fit: BoxFit.contain,
            frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
              if (wasSynchronouslyLoaded || frame != null) {
                return ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: child,
                );
              }
              return _fallbackCompactHeaderBrand();
            },
            errorBuilder: (_, _, _) => _fallbackCompactHeaderBrand(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        sedeNombre != null ? 'Huancayo · Sede $sedeNombre' : subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.mutedText,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (sedes.isNotEmpty && onSelectSede != null)
            PopupMenuButton<Sede>(
              color: AppTheme.cardDark,
              onSelected: onSelectSede,
              itemBuilder: (ctx) => sedes
                  .map((s) => PopupMenuItem<Sede>(
                        value: s,
                        child: Text('Sede ${s.nombre}',
                            style: const TextStyle(color: AppTheme.ivoryText)),
                      ))
                  .toList(),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      sedeNombre != null ? sedeNombre!.toUpperCase() : 'SEDE',
                      style: const TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        size: 16, color: AppTheme.goldLight),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 8),
          CcenteAvatar(
            user: user,
            radius: 17,
            onTap: onAvatarTap,
          ),
        ],
      ),
    );
  }
}

/// Divisor punteado sutil usado dentro de tarjetas de cita.
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 8).floor().clamp(10, 80);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: 4,
              height: 1,
              color: AppTheme.borderSubtle,
            ),
          ),
        );
      },
    );
  }
}
