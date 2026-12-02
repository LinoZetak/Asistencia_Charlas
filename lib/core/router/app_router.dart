import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/asistencia/presentation/pages/asistentes_charla_page.dart';
import '../../features/asistencia/presentation/pages/escanear_qr_page.dart';
import '../../features/asistencia/presentation/pages/por_revisar_page.dart';
import '../../features/asistencia/presentation/pages/qr_charla_page.dart';
import '../../features/asistencia/presentation/pages/subir_comprobante_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/registro_page.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/charlas/presentation/pages/charla_detalle_page.dart';
import '../../features/charlas/presentation/pages/charla_form_page.dart';
import '../../features/estudiantes/presentation/pages/buscar_estudiante_page.dart';
import '../../features/estudiantes/presentation/pages/ficha_estudiante_page.dart';
import '../../features/home/admin_home_page.dart';
import '../../features/home/estudiante_home_page.dart';

/// Navegación con protección por rol: las rutas /admin solo son accesibles
/// para administradores y todo exige sesión salvo /login y /registro.
final routerProvider = Provider<GoRouter>((ref) {
  final refrescar = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refrescar.value++);
  ref.onDispose(refrescar.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refrescar,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final ruta = state.matchedLocation;

      if (!auth.hasValue && !auth.hasError) return ruta == '/splash' ? null : '/splash';

      final usuario = auth.value;
      final enAuth = ruta == '/login' || ruta == '/registro';
      if (usuario == null) return enAuth ? null : '/login';

      final inicio = usuario.esAdmin ? '/admin' : '/estudiante';
      if (enAuth || ruta == '/splash') return inicio;
      if (ruta.startsWith('/admin') && !usuario.esAdmin) return inicio;
      if (ruta.startsWith('/estudiante') && usuario.esAdmin) return inicio;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const _SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/registro', builder: (_, _) => const RegistroPage()),
      GoRoute(
        path: '/estudiante',
        builder: (_, _) => const EstudianteHomePage(),
        routes: [GoRoute(path: 'escanear', builder: (_, _) => const EscanearQrPage())],
      ),
      GoRoute(
        path: '/charla/:id',
        builder: (_, s) => CharlaDetallePage(charlaId: s.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'comprobante',
            builder: (_, s) => SubirComprobantePage(charlaId: s.pathParameters['id']!),
          ),
        ],
      ),
      GoRoute(
        path: '/admin',
        builder: (_, _) => const AdminHomePage(),
        routes: [
          GoRoute(path: 'charla/nueva', builder: (_, _) => const CharlaFormPage()),
          GoRoute(path: 'revisar', builder: (_, _) => const PorRevisarPage()),
          GoRoute(
            path: 'estudiantes',
            builder: (_, _) => const BuscarEstudiantePage(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, s) => FichaEstudiantePage(estudianteId: s.pathParameters['id']!),
              ),
            ],
          ),
          GoRoute(
            path: 'charla/:id/editar',
            builder: (_, s) => CharlaFormPage(charlaId: s.pathParameters['id']),
          ),
          GoRoute(
            path: 'charla/:id/qr',
            builder: (_, s) => QrCharlaPage(charlaId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'charla/:id/asistentes',
            builder: (_, s) => AsistentesCharlaPage(charlaId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
});

class _SplashPage extends StatelessWidget {
  const _SplashPage();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
