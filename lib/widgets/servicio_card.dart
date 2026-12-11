import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../config/app_theme.dart';
import '../models/servicio_model.dart';

class ServicioCard extends StatelessWidget {
  final Servicio servicio;
  final VoidCallback onReservar;
  final VoidCallback? onVerDetalles;

  const ServicioCard({
    super.key,
    required this.servicio,
    required this.onReservar,
    this.onVerDetalles,
  });

  String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0 && m > 0) return '${h}h ${m}m';
    if (h > 0) return '${h}h';
    return '${m}m';
  }

  String _badgeTag(Servicio srv) {
    final name = srv.nombre.toLowerCase();
    if (name.contains('japon')) return 'MÁS SOLICITADO';
    if (name.contains('brasil')) return '100% ORGÁNICO';
    if (name.contains('botox')) return 'SOS RESCATE';
    return 'ALTA GAMA';
  }

  @override
  Widget build(BuildContext context) {
    final mediaUrl = ApiConfig.resolveMediaUrl(servicio.imagenUrl);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera visual oscura estilo póster de cartelera (imagen real o fallback)
          SizedBox(
            height: mediaUrl != null ? 148 : 112,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _ServicioPosterFallback(),
                if (mediaUrl != null)
                  Image.network(
                    mediaUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        color: AppTheme.surfaceElevated,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: AppTheme.goldPrimary,
                          ),
                        ),
                      );
                    },
                    errorBuilder: (_, _, _) => const _ServicioPosterFallback(),
                  ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppTheme.bgCharcoal.withValues(alpha: mediaUrl != null ? 0.35 : 0.0),
                        AppTheme.bgCharcoal.withValues(alpha: mediaUrl != null ? 0.72 : 0.0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.bgCharcoal.withValues(alpha: 0.84),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star_rounded, color: AppTheme.goldPrimary, size: 13),
                            SizedBox(width: 4),
                            Text(
                              '4.9 (182)',
                              style: TextStyle(
                                color: AppTheme.ivoryText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.goldPrimary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _badgeTag(servicio),
                          style: const TextStyle(
                            color: AppTheme.bgCharcoal,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 3 chips de atributos
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _FeatureMiniChip(
                      icon: Icons.schedule_rounded,
                      label: _formatDuration(servicio.duracionBaseMin),
                    ),
                    const _FeatureMiniChip(
                      icon: Icons.verified_outlined,
                      label: '0% Formol',
                      goldAccent: true,
                    ),
                    _FeatureMiniChip(
                      icon: Icons.auto_awesome_outlined,
                      label: servicio.tipoCabelloCompatible?.isNotEmpty == true
                          ? servicio.tipoCabelloCompatible!
                          : 'Brillo Espejo',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  servicio.nombre,
                  style: const TextStyle(
                    color: AppTheme.ivoryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (servicio.descripcion.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    servicio.descripcion,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.mutedText,
                      fontSize: 12.8,
                      height: 1.38,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Precio regular',
                          style: TextStyle(color: AppTheme.mutedText, fontSize: 11),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'S/ ${servicio.precioBase.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: AppTheme.goldLight,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              '/ sesión',
                              style: TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: onVerDetalles ?? onReservar,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_today_rounded, size: 15),
                      label: const Text(
                        'Ver detalles / Reservar',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                      ),
                    ),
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

class _ServicioPosterFallback extends StatelessWidget {
  const _ServicioPosterFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF1F1A12),
            Color(0xFF141318),
            Color(0xFF282014),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -14,
            child: Icon(
              Icons.spa_rounded,
              size: 96,
              color: AppTheme.goldPrimary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureMiniChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool goldAccent;

  const _FeatureMiniChip({
    required this.icon,
    required this.label,
    this.goldAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: goldAccent
              ? AppTheme.goldPrimary.withValues(alpha: 0.4)
              : AppTheme.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13,
            color: goldAccent ? AppTheme.goldLight : AppTheme.mutedText,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: goldAccent ? AppTheme.goldLight : AppTheme.ivoryText,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
