import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import '../../models/fidelidad_model.dart';

/// Tarjeta de fidelidad de SOLO LECTURA para el perfil de la clienta.
/// Cada sede mantiene su propio conteo independiente de sellos.
/// No expone ningún control de marcación o edición (exclusivo del rol ADMIN).
class FidelidadReadonlyCard extends StatelessWidget {
  final FidelidadCuenta? cuenta;
  final String? sedeNombre;
  final bool loading;

  const FidelidadReadonlyCard({
    super.key,
    this.cuenta,
    this.sedeNombre,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final meta = cuenta?.metaSellos ?? 5;
    final actuales = cuenta?.sellosActuales ?? 0;
    final totales = cuenta?.sellosTotales ?? 0;
    final canjes = cuenta?.canjesTotales ?? 0;
    final listo = actuales >= meta;
    final filledCount = actuales.clamp(0, meta);
    final sedeLabel = (cuenta?.sedeNombre?.trim().isNotEmpty == true)
        ? cuenta!.sedeNombre!.trim()
        : (sedeNombre?.trim().isNotEmpty == true ? sedeNombre!.trim() : null);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: listo
              ? AppTheme.emeraldOk.withValues(alpha: 0.65)
              : AppTheme.goldPrimary.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.goldPrimary.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: AppTheme.goldLight,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PROGRAMA DE FIDELIDAD VIP',
                      style: TextStyle(
                        color: AppTheme.goldLight,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    Text(
                      sedeLabel != null
                          ? 'Sellos Capilares · Sede $sedeLabel'
                          : 'Sellos Capilares CCente',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.ivoryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: listo ? AppTheme.emeraldBg : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: listo
                        ? AppTheme.emeraldOk.withValues(alpha: 0.5)
                        : AppTheme.borderSubtle,
                  ),
                ),
                child: Text(
                  '$actuales / $meta sellos',
                  style: TextStyle(
                    color: listo ? AppTheme.emeraldOk : AppTheme.goldLight,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (loading)
            const LinearProgressIndicator(color: AppTheme.goldPrimary)
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(meta, (index) {
                final active = index < filledCount;
                return Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active
                        ? AppTheme.goldPrimary
                        : AppTheme.surfaceElevated,
                    border: Border.all(
                      color: active ? AppTheme.goldLight : AppTheme.borderSubtle,
                      width: 1.3,
                    ),
                  ),
                  child: Icon(
                    active ? Icons.auto_awesome_rounded : Icons.spa_outlined,
                    size: 17,
                    color: active ? AppTheme.bgCharcoal : AppTheme.mutedText,
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),
            Text(
              listo
                  ? '¡Completaste tu meta${sedeLabel != null ? ' en Sede $sedeLabel' : ''}! Solicita tu beneficio en recepción con Administración.'
                  : 'Acumula $meta visitas capilares${sedeLabel != null ? ' en Sede $sedeLabel' : ''} para desbloquear un beneficio exclusivo. '
                      'Cada sede tiene su propia tarjeta independiente.',
              style: TextStyle(
                color: listo ? AppTheme.emeraldOk : AppTheme.mutedText,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Text(
                  'Histórico: $totales sellos',
                  style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                ),
                Text(
                  'Canjes realizados: $canjes',
                  style: const TextStyle(color: AppTheme.mutedText, fontSize: 11.5),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
