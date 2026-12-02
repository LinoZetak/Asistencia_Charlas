import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatos.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../domain/entities/asistencia.dart';
import '../providers/asistencia_providers.dart';
import 'estado_asistencia_chip.dart';
import 'motivo_rechazo.dart';

/// Tarjeta de un asistente con acciones del admin: ver comprobante, validar, rechazar.
/// Se usa en el reporte por charla y en la bandeja "Por revisar".
class ItemAsistente extends ConsumerWidget {
  const ItemAsistente({super.key, required this.item, this.mostrarCharla = false});

  final AsistenteCharla item;

  /// En la bandeja "Por revisar" se indica a qué charla pertenece el comprobante.
  final bool mostrarCharla;

  Future<void> _rechazar(BuildContext context, WidgetRef ref) async {
    final motivo = await showDialog<String>(context: context, builder: (_) => const _DialogoRechazo());
    if (motivo == null || !context.mounted) return;
    await _cambiarEstado(context, ref, EstadoAsistencia.rechazado, motivo: motivo);
  }

  Future<void> _cambiarEstado(
    BuildContext context,
    WidgetRef ref,
    EstadoAsistencia estado, {
    String? motivo,
  }) async {
    try {
      await cambiarEstadoAsistencia(ref, item.asistencia, estado, motivo: motivo);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  Future<void> _verComprobante(BuildContext context, WidgetRef ref) async {
    final path = item.asistencia.comprobantePath;
    if (path == null) return;
    try {
      final url = await ref.read(asistenciaRepositoryProvider).urlComprobante(path);
      if (!context.mounted) return;
      if (path.toLowerCase().endsWith('.pdf')) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: InteractiveViewer(
                  child: Image.network(
                    url,
                    loadingBuilder: (_, child, progreso) => progreso == null
                        ? child
                        : const Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator()),
                  ),
                ),
              ),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
            ],
          ),
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = item.asistencia;
    final esComprobante = a.metodo == MetodoAsistencia.comprobante;
    final charla = mostrarCharla ? ref.watch(charlaPorIdProvider(a.charlaId)) : null;
    final tema = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (mostrarCharla)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Icon(Icons.event_note, size: 16, color: tema.colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        charla?.titulo ?? a.charlaId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tema.textTheme.labelLarge?.copyWith(color: tema.colorScheme.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ListTile(
              leading: CircleAvatar(child: Icon(esComprobante ? Icons.attach_file : Icons.qr_code_2)),
              title: Text(item.nombreEstudiante),
              subtitle: Text(
                [
                  if (item.codigoEstudiante != null) item.codigoEstudiante!,
                  formatoFechaHora(a.registradoEn),
                  esComprobante ? 'Comprobante' : 'QR',
                ].join(' · '),
              ),
              trailing: EstadoAsistenciaChip(asistencia: a, compacto: true),
            ),
            if (a.estado == EstadoAsistencia.rechazado && a.motivoRechazo != null)
              MotivoRechazo(motivo: a.motivoRechazo!),
            if (esComprobante)
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _verComprobante(context, ref),
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('Ver'),
                  ),
                  if (a.estado != EstadoAsistencia.rechazado)
                    TextButton.icon(
                      onPressed: () => _rechazar(context, ref),
                      icon: const Icon(Icons.close),
                      label: const Text('Rechazar'),
                      style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                    ),
                  if (a.estado != EstadoAsistencia.validado)
                    FilledButton.tonalIcon(
                      onPressed: () => _cambiarEstado(context, ref, EstadoAsistencia.validado),
                      icon: const Icon(Icons.check),
                      label: const Text('Validar'),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Pide al admin el motivo del rechazo (obligatorio), con atajos frecuentes.
class _DialogoRechazo extends StatefulWidget {
  const _DialogoRechazo();

  @override
  State<_DialogoRechazo> createState() => _DialogoRechazoState();
}

class _DialogoRechazoState extends State<_DialogoRechazo> {
  static const _frecuentes = [
    'La imagen no es legible',
    'El comprobante no corresponde a esta charla',
    'Falta el nombre o código del estudiante',
    'Archivo incompleto o dañado',
  ];

  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motivo = _ctrl.text.trim();
    return AlertDialog(
      title: const Text('Rechazar comprobante'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('El estudiante verá este motivo y podrá enviar un nuevo comprobante.'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in _frecuentes)
                  ActionChip(
                    label: Text(f),
                    onPressed: () => setState(() => _ctrl.text = f),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _ctrl,
              autofocus: true,
              maxLength: 200,
              maxLines: 3,
              minLines: 1,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Motivo del rechazo'),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: motivo.isEmpty ? null : () => Navigator.pop(context, motivo),
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            minimumSize: const Size(0, 40),
          ),
          child: const Text('Rechazar'),
        ),
      ],
    );
  }
}
