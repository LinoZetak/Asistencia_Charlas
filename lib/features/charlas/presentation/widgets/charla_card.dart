import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatos.dart';
import '../../domain/entities/charla.dart';

class CharlaCard extends StatelessWidget {
  const CharlaCard({super.key, required this.charla, this.onTap, this.trailing});

  final Charla charla;
  final VoidCallback? onTap;

  /// Widget opcional a la derecha (p. ej. estado de asistencia).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final color = colorDeArea(charla.area, tema.colorScheme);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Fecha(fecha: charla.fecha, color: color, pasada: charla.yaPaso),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(iconoDeArea(charla.area), size: 14, color: color),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            charla.area.toUpperCase(),
                            overflow: TextOverflow.ellipsis,
                            style: tema.textTheme.labelSmall?.copyWith(color: color, letterSpacing: .6),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(charla.titulo, style: tema.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text(charla.ponente, style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _Dato(Icons.schedule, '${charla.horaInicio} · ${formatoHoras(charla.duracionHoras)}'),
                        _Dato(Icons.place_outlined, charla.lugar),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class _Fecha extends StatelessWidget {
  const _Fecha({required this.fecha, required this.color, required this.pasada});
  final DateTime fecha;
  final Color color;
  final bool pasada;

  static const _meses = ['ENE', 'FEB', 'MAR', 'ABR', 'MAY', 'JUN', 'JUL', 'AGO', 'SET', 'OCT', 'NOV', 'DIC'];

  @override
  Widget build(BuildContext context) {
    final c = pasada ? Theme.of(context).colorScheme.outline : color;
    return Container(
      width: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text('${fecha.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: c)),
          Text(_meses[fecha.month - 1], style: TextStyle(fontSize: 11, color: c, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.texto);
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.bodySmall;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 14, color: estilo?.color),
        const SizedBox(width: 4),
        Flexible(child: Text(texto, style: estilo, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
