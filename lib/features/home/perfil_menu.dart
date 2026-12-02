import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/presentation/providers/auth_providers.dart';
import '../sync/sync_controller.dart';

/// Avatar en la AppBar con datos del usuario, sincronización y cierre de sesión.
class PerfilMenu extends ConsumerWidget {
  const PerfilMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usuario = ref.watch(authControllerProvider).value;
    if (usuario == null) return const SizedBox.shrink();
    final inicial = usuario.nombreCompleto.characters.first.toUpperCase();

    return PopupMenuButton<String>(
      tooltip: 'Perfil',
      icon: CircleAvatar(radius: 16, child: Text(inicial)),
      onSelected: (op) async {
        switch (op) {
          case 'sync':
            await ref.read(syncControllerProvider.notifier).sincronizar();
          case 'salir':
            final pendientes = ref.read(syncControllerProvider).pendientes;
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Cerrar sesión'),
                content: Text(pendientes > 0
                    ? 'Tienes $pendientes asistencia(s) sin sincronizar. Se enviarán cuando vuelvas a iniciar sesión con esta cuenta. ¿Continuar?'
                    : '¿Deseas cerrar sesión?'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salir')),
                ],
              ),
            );
            if (ok == true) await ref.read(authControllerProvider.notifier).cerrarSesion();
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          enabled: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(usuario.nombreCompleto),
            subtitle: Text([
              if (usuario.codigo != null) 'Código ${usuario.codigo}',
              usuario.esAdmin ? 'Administrador / Ponente' : 'Estudiante',
            ].join(' · ')),
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(value: 'sync', child: ListTile(leading: Icon(Icons.sync), title: Text('Sincronizar ahora'))),
        const PopupMenuItem(value: 'salir', child: ListTile(leading: Icon(Icons.logout), title: Text('Cerrar sesión'))),
      ],
    );
  }
}
