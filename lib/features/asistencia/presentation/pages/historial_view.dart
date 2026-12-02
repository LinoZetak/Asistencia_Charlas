import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/descargas.dart';
import '../../../../core/utils/formatos.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../charlas/domain/entities/charla.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../../sync/sync_controller.dart';
import '../../data/services/certificado_pdf.dart';
import '../../domain/entities/asistencia.dart';
import '../providers/asistencia_providers.dart';
import '../widgets/estado_asistencia_chip.dart';
import '../widgets/motivo_rechazo.dart';

/// Historial del estudiante: horas acumuladas y estado de cada registro.
class HistorialView extends ConsumerWidget {
  const HistorialView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asistencias = ref.watch(misAsistenciasProvider);
    final resumen = ref.watch(resumenAsistenciasProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(syncControllerProvider.notifier).sincronizar(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _Resumen(resumen: resumen),
          const SizedBox(height: 16),
          ...asistencias.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (e, _) => [Text(mensajeDeError(e))],
            data: (lista) => lista.isEmpty
                ? [
                    const SizedBox(height: 40),
                    const Icon(Icons.event_available_outlined, size: 48),
                    const SizedBox(height: 8),
                    const Text(
                      'Aún no registras asistencias.\nEscanea el QR del ponente en la próxima charla.',
                      textAlign: TextAlign.center,
                    ),
                  ]
                : [for (final a in lista) _ItemAsistencia(asistencia: a)],
          ),
        ],
      ),
    );
  }
}

class _Resumen extends StatelessWidget {
  const _Resumen({required this.resumen});
  final ResumenAsistencias resumen;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      color: tema.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Horas acumuladas (validadas)',
              style: tema.textTheme.labelLarge?.copyWith(color: tema.colorScheme.onPrimaryContainer),
            ),
            Text(
              formatoHoras(resumen.horasValidadas),
              style: tema.textTheme.displaySmall?.copyWith(
                color: tema.colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _Contador('Validadas', resumen.charlasValidadas, Colors.green.shade700),
                _Contador('En revisión', resumen.pendientes, Colors.orange.shade800),
                _Contador('Rechazadas', resumen.rechazadas, Colors.red.shade700),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Contador extends StatelessWidget {
  const _Contador(this.etiqueta, this.valor, this.color);
  final String etiqueta;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$valor',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
          ),
          Text(etiqueta, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    ),
  );
}

class _ItemAsistencia extends ConsumerWidget {
  const _ItemAsistencia({required this.asistencia});
  final Asistencia asistencia;

  Future<void> _descargarCertificado(BuildContext context, WidgetRef ref, Charla charla) async {
    final messenger = ScaffoldMessenger.of(context);
    final usuario = ref.read(usuarioActualProvider);
    try {
      final logo = (await rootBundle.load('assets/branding/logo.png')).buffer.asUint8List();
      final pdf = await CertificadoPdf.generar(
        asistencia: asistencia,
        charla: charla,
        nombreEstudiante: usuario.nombreCompleto,
        codigoEstudiante: usuario.codigo,
        logoPng: logo,
      );
      final guardado = await guardarArchivo(
        nombre: 'certificado_${charla.id}_${usuario.codigo ?? usuario.id.substring(0, 8)}.pdf',
        bytes: pdf,
        mimeType: 'application/pdf',
      );
      if (guardado) messenger.showSnackBar(const SnackBar(content: Text('Certificado descargado')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('No se pudo generar el certificado: ${mensajeDeError(e)}')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final charla = ref.watch(charlaPorIdProvider(asistencia.charlaId));
    final metodo = asistencia.metodo == MetodoAsistencia.qr ? 'Código QR' : 'Comprobante';
    final validada = asistencia.estado == EstadoAsistencia.validado &&
        asistencia.syncStatus == SyncStatus.sincronizado;
    final motivo = asistencia.estado == EstadoAsistencia.rechazado ? asistencia.motivoRechazo : null;

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            onTap: charla == null ? null : () => context.push('/charla/${charla.id}'),
            leading: Icon(asistencia.metodo == MetodoAsistencia.qr ? Icons.qr_code_2 : Icons.attach_file),
            title: Text(charla?.titulo ?? asistencia.charlaId, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$metodo · ${formatoFechaHora(asistencia.registradoEn)}'
                  '${charla != null ? ' · ${formatoHoras(charla.duracionHoras)}' : ''}',
                ),
                if (asistencia.errorSync != null)
                  Text(asistencia.errorSync!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ),
            trailing: EstadoAsistenciaChip(asistencia: asistencia, compacto: true),
          ),
          if (motivo != null) MotivoRechazo(motivo: motivo),
          if (validada && charla != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonalIcon(
                  onPressed: () => _descargarCertificado(context, ref, charla),
                  icon: const Icon(Icons.workspace_premium_outlined),
                  label: const Text('Certificado'),
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
