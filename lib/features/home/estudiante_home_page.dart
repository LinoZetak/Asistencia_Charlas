import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/estado_conexion_banner.dart';
import '../asistencia/presentation/pages/historial_view.dart';
import '../asistencia/presentation/providers/asistencia_providers.dart';
import '../asistencia/presentation/widgets/estado_asistencia_chip.dart';
import '../charlas/presentation/widgets/catalogo_view.dart';
import '../sync/sync_controller.dart';
import 'perfil_menu.dart';

class EstudianteHomePage extends ConsumerStatefulWidget {
  const EstudianteHomePage({super.key});

  @override
  ConsumerState<EstudianteHomePage> createState() => _EstudianteHomePageState();
}

class _EstudianteHomePageState extends ConsumerState<EstudianteHomePage> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(syncControllerProvider.notifier).sincronizar());
  }

  @override
  Widget build(BuildContext context) {
    return AvisosSync(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_tab == 0 ? 'Catálogo de charlas' : 'Mi historial'),
          actions: const [PerfilMenu()],
        ),
        body: Column(
          children: [
            const EstadoConexionBanner(),
            Expanded(
              child: IndexedStack(
                index: _tab,
                children: [
                  CatalogoView(
                    onTapCharla: (c) => context.push('/charla/${c.id}'),
                    trailingBuilder: (c) {
                      final a = ref.watch(miAsistenciaEnCharlaProvider(c.id));
                      return a == null ? null : EstadoAsistenciaChip(asistencia: a, compacto: true);
                    },
                  ),
                  const HistorialView(),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => context.push('/estudiante/escanear'),
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Escanear QR'),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note), label: 'Charlas'),
            NavigationDestination(icon: Icon(Icons.history), label: 'Historial'),
          ],
        ),
      ),
    );
  }
}
