import 'package:flutter/material.dart';

/// Contenedor común de las pantallas de login/registro. Centra el formulario
/// y limita su ancho para verse bien en teléfonos y tablets.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.child,
    this.mostrarAtras = false,
  });

  final String titulo;
  final String subtitulo;
  final Widget child;
  final bool mostrarAtras;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: mostrarAtras ? AppBar() : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/branding/logo.png',
                      width: 88,
                      height: 88,
                      semanticLabel: 'Logo de Asistencia UNSAAC',
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(titulo, textAlign: TextAlign.center, style: tema.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    subtitulo,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodyMedium?.copyWith(color: tema.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'EPIIS · UNSAAC',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.labelMedium?.copyWith(color: tema.colorScheme.primary),
                  ),
                  const SizedBox(height: 28),
                  child,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
