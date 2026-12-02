import 'package:flutter/material.dart';

import '../../domain/entities/asistencia.dart';

/// Chip con el estado de validación (y si aún no se sincroniza).
class EstadoAsistenciaChip extends StatelessWidget {
  const EstadoAsistenciaChip({super.key, required this.asistencia, this.compacto = false});

  final Asistencia asistencia;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final (texto, icono, color) = switch ((asistencia.estado, asistencia.syncStatus)) {
      (_, SyncStatus.pendiente) => ('Sin sincronizar', Icons.cloud_upload_outlined, Colors.blueGrey),
      (EstadoAsistencia.validado, _) => ('Validado', Icons.verified, Colors.green.shade700),
      (EstadoAsistencia.pendiente, _) => ('En revisión', Icons.hourglass_top, Colors.orange.shade800),
      (EstadoAsistencia.rechazado, _) => ('Rechazado', Icons.cancel_outlined, Colors.red.shade700),
    };

    if (compacto) {
      return Tooltip(message: texto, child: Icon(icono, color: color));
    }

    return Chip(
      avatar: Icon(icono, size: 16, color: color),
      label: Text(
        texto,
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
      backgroundColor: color.withValues(alpha: .1),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
    );
  }
}
