import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/feriados_providers.dart';

/// Aviso que solo aparece si [fecha] es feriado nacional del Perú.
class AvisoFeriado extends ConsumerWidget {
  const AvisoFeriado({super.key, required this.fecha, this.mensaje});

  final DateTime fecha;

  /// Texto adicional debajo del nombre del feriado.
  final String? mensaje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    final feriado = ref.watch(feriadoDelDiaProvider(dia));
    if (feriado == null) return const SizedBox.shrink();

    final esquema = Theme.of(context).colorScheme;
    final extra = mensaje == null ? '' : '\n$mensaje';
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: esquema.tertiaryContainer, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.event_busy_outlined, color: esquema.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Feriado nacional: ${feriado.nombre}.$extra',
              style: TextStyle(color: esquema.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
