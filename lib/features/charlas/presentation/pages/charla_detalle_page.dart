import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatos.dart';
import '../../../asistencia/domain/entities/asistencia.dart';
import '../../../asistencia/presentation/providers/asistencia_providers.dart';
import '../../../asistencia/presentation/widgets/estado_asistencia_chip.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../feriados/presentation/widgets/aviso_feriado.dart';
import '../../domain/entities/charla.dart';
import '../providers/charlas_providers.dart';

class CharlaDetallePage extends ConsumerWidget {
  const CharlaDetallePage({super.key, required this.charlaId});
  final String charlaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final charla = ref.watch(charlaPorIdProvider(charlaId));
    final usuario = ref.watch(usuarioActualProvider);

    if (charla == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Charla no encontrada')));
    }

    final tema = Theme.of(context);
    final color = colorDeArea(charla.area, tema.colorScheme);

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (usuario.esAdmin)
            IconButton(
              tooltip: 'Editar',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/admin/charla/${charla.id}/editar'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Row(
            children: [
              Icon(iconoDeArea(charla.area), color: color, size: 18),
              const SizedBox(width: 6),
              Text(charla.area, style: tema.textTheme.labelLarge?.copyWith(color: color)),
              const Spacer(),
              Text(charla.id, style: tema.textTheme.labelSmall),
            ],
          ),
          const SizedBox(height: 8),
          Text(charla.titulo, style: tema.textTheme.headlineSmall),
          const SizedBox(height: 16),
          _Fila(Icons.person_outline, 'Ponente', charla.ponente),
          _Fila(Icons.event, 'Fecha', formatoFecha(charla.fecha)),
          AvisoFeriado(fecha: charla.fecha),
          _Fila(Icons.schedule, 'Horario',
              '${charla.horaInicio} – ${formatoHoraFin(charla)} (${formatoHoras(charla.duracionHoras)})'),
          _Fila(Icons.place_outlined, 'Lugar', charla.lugar),
          if (charla.descripcion.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Descripción', style: tema.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(charla.descripcion, style: tema.textTheme.bodyLarge),
          ],
          const SizedBox(height: 28),
          if (usuario.esAdmin) _AccionesAdmin(charla: charla) else _AccionesEstudiante(charla: charla),
        ],
      ),
    );
  }

  static String formatoHoraFin(Charla c) =>
      '${c.fin.hour.toString().padLeft(2, '0')}:${c.fin.minute.toString().padLeft(2, '0')}';
}

class _Fila extends StatelessWidget {
  const _Fila(this.icono, this.etiqueta, this.valor);
  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(icono),
        title: Text(etiqueta, style: Theme.of(context).textTheme.labelMedium),
        subtitle: Text(valor, style: Theme.of(context).textTheme.bodyLarge),
      );
}

class _AccionesAdmin extends StatelessWidget {
  const _AccionesAdmin({required this.charla});
  final Charla charla;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () => context.push('/admin/charla/${charla.id}/qr'),
            icon: const Icon(Icons.qr_code_2),
            label: const Text('Mostrar QR de asistencia'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => context.push('/admin/charla/${charla.id}/asistentes'),
            icon: const Icon(Icons.groups_outlined),
            label: const Text('Asistentes y comprobantes'),
          ),
        ],
      );
}

class _AccionesEstudiante extends ConsumerWidget {
  const _AccionesEstudiante({required this.charla});
  final Charla charla;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asistencia = ref.watch(miAsistenciaEnCharlaProvider(charla.id));
    final puedeRegistrar = asistencia == null || asistencia.estado == EstadoAsistencia.rechazado;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (asistencia != null)
          Card(
            child: ListTile(
              title: const Text('Tu asistencia'),
              subtitle: Text(
                asistencia.errorSync ??
                    'Registrada el ${formatoFechaHora(asistencia.registradoEn)} '
                        'por ${asistencia.metodo == MetodoAsistencia.qr ? 'QR' : 'comprobante'}',
              ),
              trailing: EstadoAsistenciaChip(asistencia: asistencia),
            ),
          ),
        if (puedeRegistrar) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => context.push('/estudiante/escanear'),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Marcar asistencia con QR'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            onPressed: () => context.push('/charla/${charla.id}/comprobante'),
            icon: const Icon(Icons.attach_file),
            label: const Text('Subir comprobante (foto o PDF)'),
          ),
          const SizedBox(height: 6),
          Text(
            'Usa el comprobante solo si no pudiste escanear el QR. El ponente lo revisará.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
