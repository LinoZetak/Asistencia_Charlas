import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatos.dart';
import '../../../sync/sync_controller.dart';
import '../../domain/entities/charla.dart';
import '../providers/charlas_providers.dart';
import 'charla_card.dart';

/// Catálogo con búsqueda y filtros por fecha, área y ponente.
/// Lo usan tanto el estudiante como el administrador.
class CatalogoView extends ConsumerWidget {
  const CatalogoView({super.key, required this.onTapCharla, this.trailingBuilder});

  final void Function(Charla) onTapCharla;
  final Widget? Function(Charla)? trailingBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final charlas = ref.watch(charlasFiltradasProvider);

    return Column(
      children: [
        const _BarraFiltros(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => ref.read(syncControllerProvider.notifier).sincronizar(),
            child: charlas.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => _Mensaje(icono: Icons.error_outline, texto: mensajeDeError(e)),
              data: (lista) {
                if (lista.isEmpty) {
                  return const _Mensaje(icono: Icons.search_off, texto: 'No hay charlas con esos filtros');
                }
                final proximas = lista.where((c) => !c.yaPaso).toList();
                final pasadas = lista.where((c) => c.yaPaso).toList().reversed.toList();
                return ListView(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (proximas.isNotEmpty) _Seccion('Próximas (${proximas.length})'),
                    for (final c in proximas)
                      CharlaCard(charla: c, onTap: () => onTapCharla(c), trailing: trailingBuilder?.call(c)),
                    if (pasadas.isNotEmpty) _Seccion('Realizadas (${pasadas.length})'),
                    for (final c in pasadas)
                      CharlaCard(charla: c, onTap: () => onTapCharla(c), trailing: trailingBuilder?.call(c)),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _BarraFiltros extends ConsumerWidget {
  const _BarraFiltros();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtro = ref.watch(filtroCharlasProvider);
    final ctrl = ref.read(filtroCharlasProvider.notifier);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Column(
        children: [
          SearchBar(
            hintText: 'Buscar por título, ponente o tema',
            leading: const Icon(Icons.search),
            elevation: const WidgetStatePropertyAll(0),
            onChanged: ctrl.texto,
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ChipFecha(fecha: filtro.fecha, onCambio: ctrl.fecha),
                const SizedBox(width: 8),
                _ChipMenu(
                  etiqueta: 'Área',
                  icono: Icons.category_outlined,
                  valor: filtro.area,
                  opciones: ref.watch(areasProvider),
                  onCambio: ctrl.area,
                ),
                const SizedBox(width: 8),
                _ChipMenu(
                  etiqueta: 'Ponente',
                  icono: Icons.person_outline,
                  valor: filtro.ponente,
                  opciones: ref.watch(ponentesProvider),
                  onCambio: ctrl.ponente,
                ),
                if (filtro.area != null || filtro.ponente != null || filtro.fecha != null) ...[
                  const SizedBox(width: 8),
                  ActionChip(
                    avatar: const Icon(Icons.clear, size: 18),
                    label: const Text('Limpiar'),
                    onPressed: () {
                      ctrl.area(null);
                      ctrl.ponente(null);
                      ctrl.fecha(null);
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipFecha extends StatelessWidget {
  const _ChipFecha({required this.fecha, required this.onCambio});
  final DateTime? fecha;
  final void Function(DateTime?) onCambio;

  @override
  Widget build(BuildContext context) => FilterChip(
        avatar: const Icon(Icons.event, size: 18),
        label: Text(fecha == null ? 'Fecha' : formatoFechaCorta(fecha!)),
        selected: fecha != null,
        onSelected: (_) async {
          if (fecha != null) return onCambio(null);
          final elegida = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(2024),
            lastDate: DateTime(2030),
          );
          if (elegida != null) onCambio(elegida);
        },
      );
}

class _ChipMenu extends StatelessWidget {
  const _ChipMenu({
    required this.etiqueta,
    required this.icono,
    required this.valor,
    required this.opciones,
    required this.onCambio,
  });

  final String etiqueta;
  final IconData icono;
  final String? valor;
  final List<String> opciones;
  final void Function(String?) onCambio;

  @override
  Widget build(BuildContext context) => FilterChip(
        avatar: Icon(icono, size: 18),
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 180),
          child: Text(valor ?? etiqueta, overflow: TextOverflow.ellipsis),
        ),
        selected: valor != null,
        onSelected: (_) async {
          if (valor != null) return onCambio(null);
          final elegido = await showModalBottomSheet<String>(
            context: context,
            showDragHandle: true,
            builder: (_) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text('Filtrar por ${etiqueta.toLowerCase()}',
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  for (final o in opciones)
                    ListTile(title: Text(o), onTap: () => Navigator.pop(context, o)),
                ],
              ),
            ),
          );
          if (elegido != null) onCambio(elegido);
        },
      );
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
        child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
      );
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Icon(icono, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          Text(texto, textAlign: TextAlign.center),
        ],
      );
}
