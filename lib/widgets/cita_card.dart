import 'package:flutter/material.dart';
import '../config/app_theme.dart';
import '../models/cita_model.dart';
import 'estado_badge.dart';

class CitaCard extends StatelessWidget {
  final Cita cita;
  final bool showClientInfo;
  final bool showEstilistaInfo;
  final List<Widget> actions;

  const CitaCard({
    super.key,
    required this.cita,
    this.showClientInfo = false,
    this.showEstilistaInfo = true,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.cardDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: cita.sinEstilista && showEstilistaInfo
              ? AppTheme.amberWarn.withValues(alpha: 0.65)
              : AppTheme.borderSubtle,
          width: cita.sinEstilista && showEstilistaInfo ? 1.4 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EstadoBadge(estado: cita.estado),
                const SizedBox(width: 8),
                OrigenBadge(origen: cita.origen),
                const Spacer(),
                Text(
                  'S/ ${cita.montoTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: AppTheme.goldLight,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              cita.servicioNombre,
              style: const TextStyle(
                color: AppTheme.ivoryText,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _InfoChip(icon: Icons.event_rounded, label: cita.fechaCita),
                _InfoChip(
                  icon: Icons.access_time_filled_rounded,
                  label: '${cita.horaInicio} - ${cita.horaFin} (${cita.duracionCalculadaMin} min)',
                ),
                _InfoChip(
                  icon: Icons.location_on_rounded,
                  label: 'Sede ${cita.sedeNombre}',
                ),
              ],
            ),
            if (showClientInfo) ...[
              const SizedBox(height: 8),
              _InfoChip(
                icon: Icons.person_rounded,
                label: cita.clienteTelefono.isNotEmpty
                    ? '${cita.clienteNombre} · ${cita.clienteTelefono}'
                    : cita.clienteNombre,
              ),
            ],
            if (showEstilistaInfo) ...[
              const SizedBox(height: 6),
              _InfoChip(
                icon: Icons.content_cut_rounded,
                label: cita.estilistaNombre ?? 'Sin asignar / Cualquiera disponible',
                highlight: cita.sinEstilista,
              ),
            ],
            if (cita.notasDiagnostico != null && cita.notasDiagnostico!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Notas: ${cita.notasDiagnostico}',
                style: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 12.5,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
            if (actions.isNotEmpty) ...[
              const Divider(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool highlight;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = highlight ? AppTheme.amberWarn : AppTheme.mutedText;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: highlight ? AppTheme.amberWarn : AppTheme.goldPrimary),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
