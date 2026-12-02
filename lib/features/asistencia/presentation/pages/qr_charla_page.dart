import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/qr_token.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';

final _secretoQrProvider = FutureProvider.autoDispose.family<String, String>(
  (ref, charlaId) => ref.watch(charlaRepositoryProvider).obtenerSecretoQr(charlaId),
);

/// Pantalla del ponente: QR dinámico que se regenera cada 30 segundos.
class QrCharlaPage extends ConsumerStatefulWidget {
  const QrCharlaPage({super.key, required this.charlaId});
  final String charlaId;

  @override
  ConsumerState<QrCharlaPage> createState() => _QrCharlaPageState();
}

class _QrCharlaPageState extends ConsumerState<QrCharlaPage> {
  late final Timer _timer;
  DateTime _ahora = DateTime.now();

  /// Ancla el ciclo de 30 s al momento en que se abre esta pantalla.
  late final int _desfase;

  @override
  void initState() {
    super.initState();
    _desfase = QrToken.desfaseDesde(_ahora);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _ahora = DateTime.now()));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final charla = ref.watch(charlaPorIdProvider(widget.charlaId));
    final secreto = ref.watch(_secretoQrProvider(widget.charlaId));
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('QR de asistencia')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: secreto.when(
            loading: () => const CircularProgressIndicator(),
            error: (e, _) => Column(
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text(mensajeDeError(e), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.invalidate(_secretoQrProvider(widget.charlaId)),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
            data: (s) {
              final token = QrToken.generar(
                secret: s,
                charlaId: widget.charlaId,
                ahora: _ahora,
                desfase: _desfase,
              );
              final restantes = QrToken.segundosRestantes(_ahora, _desfase);
              final lado = (MediaQuery.sizeOf(context).shortestSide - 48).clamp(200.0, 420.0);

              return Column(
                children: [
                  Text(
                    charla?.titulo ?? widget.charlaId,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.titleLarge,
                  ),
                  if (charla != null) Text(charla.ponente, style: tema.textTheme.bodyMedium),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: QrImageView(
                        key: ValueKey(token.ventana),
                        data: token.codificar(),
                        size: lado,
                        backgroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: lado,
                    child: LinearProgressIndicator(
                      value: restantes / QrToken.segundosPorVentana,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('El código cambia en $restantes s', style: tema.textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  Text(
                    'Los estudiantes deben escanear este código desde la app.\n'
                    'Un QR fotografiado deja de ser válido en aproximadamente 1 minuto.',
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
