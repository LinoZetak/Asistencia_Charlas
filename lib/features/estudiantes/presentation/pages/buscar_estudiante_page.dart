import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/estudiante.dart';
import '../providers/estudiantes_providers.dart';

/// Buscador del administrador: por código universitario o por nombre/apellido.
class BuscarEstudiantePage extends ConsumerStatefulWidget {
  const BuscarEstudiantePage({super.key});

  @override
  ConsumerState<BuscarEstudiantePage> createState() => _BuscarEstudiantePageState();
}

class _BuscarEstudiantePageState extends ConsumerState<BuscarEstudiantePage> {
  final _consulta = TextEditingController();

  @override
  void dispose() {
    _consulta.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final estudiantes = ref.watch(estudiantesProvider);
    final texto = _consulta.text.trim();

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar estudiante')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _consulta,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Código o nombre (p. ej. 215678 o quispe)',
                suffixIcon: texto.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Borrar',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_consulta.clear),
                      ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(estudiantesProvider.future),
              child: estudiantes.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => _Mensaje(
                  icono: Icons.cloud_off,
                  texto: 'No se pudo cargar la lista de estudiantes.\n${mensajeDeError(e)}',
                ),
                data: (lista) {
                  if (lista.isEmpty) {
                    return const _Mensaje(icono: Icons.group_off_outlined, texto: 'Aún no hay estudiantes registrados');
                  }
                  final encontrados = lista.where((e) => e.coincideCon(texto)).toList();
                  if (encontrados.isEmpty) {
                    return _Mensaje(
                      icono: Icons.person_search_outlined,
                      texto: 'Ningún estudiante coincide con "$texto"',
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: encontrados.length + 1,
                    itemBuilder: (context, i) {
                      if (i == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                          child: Text(
                            texto.isEmpty
                                ? '${lista.length} estudiante(s) registrados'
                                : '${encontrados.length} de ${lista.length} estudiante(s)',
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        );
                      }
                      return _ItemEstudiante(estudiante: encontrados[i - 1]);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemEstudiante extends StatelessWidget {
  const _ItemEstudiante({required this.estudiante});
  final Estudiante estudiante;

  @override
  Widget build(BuildContext context) {
    final e = estudiante;
    final iniciales = [
      e.nombres,
      e.apellidos,
    ].where((s) => s.trim().isNotEmpty).map((s) => s.trim()[0].toUpperCase()).join();
    return ListTile(
      leading: CircleAvatar(child: Text(iniciales.isEmpty ? '?' : iniciales)),
      title: Text(e.nombreCompleto),
      subtitle: Text(e.codigo == null ? e.email : 'Código ${e.codigo}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push('/admin/estudiantes/${e.id}'),
    );
  }
}

class _Mensaje extends StatelessWidget {
  const _Mensaje({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => ListView(
    children: [
      const SizedBox(height: 80),
      Icon(icono, size: 48),
      const SizedBox(height: 12),
      Text(texto, textAlign: TextAlign.center),
    ],
  );
}
