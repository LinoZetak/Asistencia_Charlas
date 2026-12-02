import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/formatos.dart';
import '../../core/widgets/estado_conexion_banner.dart';
import '../asistencia/presentation/providers/asistencia_providers.dart';
import '../charlas/domain/entities/charla.dart';
import '../charlas/domain/repositories/charla_repository.dart';
import '../feriados/domain/repositories/feriado_repository.dart';
import '../feriados/presentation/providers/feriados_providers.dart';
import '../charlas/presentation/providers/charlas_providers.dart';
import '../charlas/presentation/widgets/catalogo_view.dart';
import '../sync/sync_controller.dart';
import 'perfil_menu.dart';

class AdminHomePage extends ConsumerStatefulWidget {
  const AdminHomePage({super.key});

  @override
  ConsumerState<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends ConsumerState<AdminHomePage> {
  bool _importando = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(syncControllerProvider.notifier).sincronizar());
  }

  Future<void> _importar({required bool desdeArchivo}) async {
    String? contenido; // null = CSV incluido en la app
    if (desdeArchivo) {
      final archivo = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['csv', 'txt']);
      if (archivo == null) return;
      contenido = utf8.decode(await archivo.xFile.readAsBytes(), allowMalformed: true);
    }

    setState(() => _importando = true);
    try {
      final r = await ref.read(charlasProvider.notifier).importarCsv(contenido);
      final enFeriado = await _charlasEnFeriado(r.charlas);
      if (mounted) await _mostrarResultado(r, enFeriado);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    } finally {
      if (mounted) setState(() => _importando = false);
    }
  }

  /// Consulta la API de feriados para las charlas importadas ("CC-301 → Navidad").
  Future<List<String>> _charlasEnFeriado(List<Charla> charlas) async {
    final avisos = <String>[];
    for (final anio in {for (final c in charlas) c.fecha.year}) {
      final feriados = await ref.read(feriadosDelAnioProvider(anio).future);
      for (final c in charlas.where((c) => c.fecha.year == anio)) {
        final f = feriadoEn(feriados, c.fecha);
        if (f != null) avisos.add('${c.id} (${formatoFechaCorta(c.fecha)}): ${f.nombre}');
      }
    }
    return avisos;
  }

  Future<void> _mostrarResultado(ResultadoImportacion r, List<String> enFeriado) => showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(r.importadas > 0 ? Icons.check_circle_outline : Icons.error_outline),
      title: Text('${r.importadas} charla(s) importada(s)'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (r.importadas > 0)
              Text(
                r.enServidor
                    ? 'Guardadas en el servidor y en el dispositivo.'
                    : 'Guardadas solo en el dispositivo (sin conexión). Vuelve a importar cuando tengas Internet.',
              ),
            if (r.errores.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Filas con errores (${r.errores.length}):', style: const TextStyle(fontWeight: FontWeight.bold)),
              for (final e in r.errores) Text('• $e'),
            ],
            if (enFeriado.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Programadas en feriado nacional (${enFeriado.length}):',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final f in enFeriado) Text('• $f'),
            ],
          ],
        ),
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Aceptar'))],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AvisosSync(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Gestión de charlas'),
          actions: [
            IconButton(
              tooltip: 'Buscar estudiante',
              icon: const Icon(Icons.person_search_outlined),
              onPressed: () => context.push('/admin/estudiantes'),
            ),
            const _CampanaPorRevisar(),
            PopupMenuButton<bool>(
              tooltip: 'Carga masiva CSV',
              icon: _importando
                  ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.upload_file),
              enabled: !_importando,
              onSelected: (desdeArchivo) => _importar(desdeArchivo: desdeArchivo),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: true,
                  child: ListTile(leading: Icon(Icons.folder_open), title: Text('Importar CSV desde archivo')),
                ),
                PopupMenuItem(
                  value: false,
                  child: ListTile(
                    leading: Icon(Icons.inventory_2_outlined),
                    title: Text('Importar charlas_cc_unsaac.csv'),
                    subtitle: Text('Catálogo incluido en la app'),
                  ),
                ),
              ],
            ),
            const PerfilMenu(),
          ],
        ),
        body: Column(
          children: [
            const EstadoConexionBanner(),
            Expanded(child: CatalogoView(onTapCharla: (c) => context.push('/charla/${c.id}'))),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/admin/charla/nueva'),
          icon: const Icon(Icons.add),
          label: const Text('Nueva charla'),
        ),
      ),
    );
  }
}

/// Campana con el número de comprobantes pendientes de validar (se actualiza
/// en tiempo real). Al tocarla abre la bandeja "Por revisar".
class _CampanaPorRevisar extends ConsumerWidget {
  const _CampanaPorRevisar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(comprobantesPorRevisarProvider).value?.length ?? 0;
    return IconButton(
      tooltip: total == 0 ? 'Sin comprobantes por revisar' : '$total comprobante(s) por revisar',
      onPressed: () => context.push('/admin/revisar'),
      icon: Badge(
        isLabelVisible: total > 0,
        label: Text(total > 99 ? '99+' : '$total'),
        child: Icon(total > 0 ? Icons.notifications_active : Icons.notifications_none),
      ),
    );
  }
}
