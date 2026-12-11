import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/cita_model.dart';

class WhatsappLaunchResult {
  final bool launched;
  final String destino;
  final String message;

  const WhatsappLaunchResult({
    required this.launched,
    required this.destino,
    required this.message,
  });
}

class WhatsappHelper {
  /// Número de prueba del salón para recibir recordatorios automáticos de clientas.
  static const String clientReminderTestNumber = '51952374060';

  static String? normalizePePhone(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return null;
    if (digits.length == 9) return '51$digits';
    if (digits.startsWith('51') && digits.length >= 11) return digits;
    if (digits.length >= 9) return digits;
    return null;
  }

  static String formatAmPm(String hhmmss) {
    final parts = hhmmss.split(':');
    final h = int.tryParse(parts[0]) ?? 9;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    final suffix = h >= 12 ? 'PM' : 'AM';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $suffix';
  }

  static String buildClientToSalonReminder({
    required Cita cita,
    String? clientaNombre,
  }) {
    final nombre = (clientaNombre != null && clientaNombre.trim().isNotEmpty)
        ? clientaNombre.trim()
        : (cita.clienteNombre.trim().isNotEmpty
            ? cita.clienteNombre.trim()
            : 'una clienta');
    return 'Hola CCENTE Salon Spa, soy $nombre. '
        'Envío recordatorio automático de mi cita en Sede ${cita.sedeNombre} '
        'para ${cita.servicioNombre} el ${cita.fechaCita} a las ${formatAmPm(cita.horaInicio)}. '
        '¡Por favor confirmar mi atención!';
  }

  static Future<WhatsappLaunchResult> openWhatsApp({
    required String? phoneNumber,
    required String message,
  }) async {
    final normalized = normalizePePhone(phoneNumber);
    if (normalized == null) {
      try {
        await Clipboard.setData(ClipboardData(text: message));
      } catch (_) {}
      return WhatsappLaunchResult(
        launched: false,
        destino: '',
        message: message,
      );
    }

    final uri = Uri.parse(
      'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}',
    );
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }

    if (!launched) {
      try {
        await Clipboard.setData(ClipboardData(text: message));
      } catch (_) {}
    }

    return WhatsappLaunchResult(
      launched: launched,
      destino: normalized,
      message: message,
    );
  }

  static Future<WhatsappLaunchResult> enviarRecordatorioSalonDesdeClienta({
    required Cita cita,
    String? clientaNombre,
  }) {
    final msg = buildClientToSalonReminder(
      cita: cita,
      clientaNombre: clientaNombre,
    );
    return openWhatsApp(
      phoneNumber: clientReminderTestNumber,
      message: msg,
    );
  }
}
