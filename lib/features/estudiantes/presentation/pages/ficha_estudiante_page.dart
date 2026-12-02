import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatos.dart';
import '../../../asistencia/domain/entities/asistencia.dart';
import '../../../asistencia/presentation/widgets/motivo_rechazo.dart';
import '../../domain/entities/ficha_estudiante.dart';
import '../providers/estudiantes_providers.dart';

enum _Filtro { todas, asistio, noAsistio }

/// Ficha del estudiante: horas, resumen y estado en cada charla del ciclo.
class FichaEstudiantePage extends ConsumerStatefulWidget {
  const FichaEstudiantePage({super.key, required this.estudianteId});
  final String estudianteId;

  @override
  ConsumerState<FichaEstudiantePage> createState() => _FichaEstudiantePageState();
}

class _FichaEstudiantePageState extends ConsumerState<FichaEstudiantePage> {
  var _filtro = _Filtro.todas;

  bool _pasaFiltro(CharlaDelEstudiante c) => switch (_filtro) {
    _Filtro.todas => true,
    _Filtro.asistio => c.estado == EstadoEnCharla.asistio,
    _Filtro.noAsistio => c.estado == EstadoEnCharla.noAsistio,
  };

  @override
  Widget build(BuildContext context) {
    final ficha = ref.watch(fichaEstudianteProvider(widget.estudianteId));

    return Scaffold(
      appBar: AppBar(title: const Text('Ficha del estudiante')),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(fichaEstudianteProvider(widget.estudianteId).future),
        child: ficha.when(
          skipLoadingOnRefresh: true,
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 80),
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text('No se pudo cargar la ficha.\n${mensajeDeError(e)}', textAlign: TextAlign.center),
            ],
          ),
          data: (f) {
            final visibles = f.charlas.where(_pasaFiltro).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _Cabecera(ficha: f),
                const SizedBox(height: 16),
                SegmentedButton<_Filtro>(
                  segments: [
                    ButtonSegment(value: _Filtro.todas, label: Text('Todas (${f.charlas.length})')),
                    ButtonSegment(
                      value: _Filtro.asistio,
                      label: Text('Asistió (${f.cuantas(EstadoEnCharla.asistio)})'),
                    ),
                    ButtonSegment(
                      value: _Filtro.noAsistio,
                      label: Text('No asistió (${f.cuantas(EstadoEnCharla.noAsistio)})'),
                    ),
                  ],
                  selected: {_filtro},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _filtro = s.first),
                ),
                const SizedBox(height: 8),
                if (visibles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: Text('No hay charlas en esta categoría', textAlign: TextAlign.center),
                  ),
                for (final c in visibles) _ItemCharla(item: c),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Cabecera extends StatelessWidget {
  const _Cabecera({required this.ficha});
  final FichaEstudiante ficha;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final e = ficha.estudiante;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e.nombreCompleto, style: tema.textTheme.titleLarge),
            const SizedBox(height: 2),
            Text([if (e.codigo != null) 'Código ${e.codigo}', e.email].join(' · '), style: tema.textTheme.bodySmall),
            const SizedBox(height: 16),
            Text('Horas acumuladas (validadas)', style: tema.textTheme.labelLarge),
            Text(
              formatoHoras(ficha.horasValidadas),
              style: tema.textTheme.displaySmall?.copyWith(
                color: tema.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final estado in EstadoEnCharla.values)
                  if (ficha.cuantas(estado) > 0)
                    Chip(
                      avatar: Icon(_estilo(estado).icono, size: 16, color: _estilo(estado).color),
                      label: Text('${_estilo(estado).texto}: ${ficha.cuantas(estado)}'),
                      visualDensity: VisualDensity.compact,
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemCharla extends StatelessWidget {
  const _ItemCharla({required this.item});
  final CharlaDelEstudiante item;

  @override
  Widget build(BuildContext context) {
    final c = item.charla;
    final a = item.asistencia;
    final estilo = _estilo(item.estado);
    final metodo = switch (a?.metodo) {
      MetodoAsistencia.qr => ' · por QR',
      MetodoAsistencia.comprobante => ' · por comprobante',
      null => '',
    };
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(estilo.icono, color: estilo.color),
            title: Text(c.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${c.id} · ${formatoFechaCorta(c.fecha)} · ${formatoHoras(c.duracionHoras)}$metodo'),
            trailing: Text(
              estilo.texto,
              style: TextStyle(color: estilo.color, fontWeight: FontWeight.w600),
            ),
            onTap: () => context.push('/charla/${c.id}'),
          ),
          if (item.estado == EstadoEnCharla.rechazado && (a?.motivoRechazo ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: MotivoRechazo(motivo: a!.motivoRechazo!),
            ),
        ],
      ),
    );
  }
}

({String texto, IconData icono, Color color}) _estilo(EstadoEnCharla e) => switch (e) {
  EstadoEnCharla.asistio => (texto: 'Asistió', icono: Icons.verified, color: Colors.green.shade700),
  EstadoEnCharla.enRevision => (texto: 'En revisión', icono: Icons.hourglass_top, color: Colors.orange.shade800),
  EstadoEnCharla.rechazado => (texto: 'Rechazado', icono: Icons.cancel_outlined, color: Colors.red.shade700),
  EstadoEnCharla.noAsistio => (texto: 'No asistió', icono: Icons.remove_circle_outline, color: Colors.grey.shade600),
  EstadoEnCharla.proxima => (texto: 'Próxima', icono: Icons.upcoming_outlined, color: Colors.blue.shade700),
};
