import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../domain/entities/asistencia.dart';
import '../providers/asistencia_providers.dart';

/// Escanea el QR dinámico mostrado por el ponente (usa la cámara).
class EscanearQrPage extends ConsumerStatefulWidget {
  const EscanearQrPage({super.key});

  @override
  ConsumerState<EscanearQrPage> createState() => _EscanearQrPageState();
}

class _EscanearQrPageState extends ConsumerState<EscanearQrPage> {
  final _scanner = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _procesando = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  Future<void> _alDetectar(BarcodeCapture captura) async {
    final valor = captura.barcodes.firstOrNull?.rawValue;
    if (valor == null || _procesando) return;
    setState(() => _procesando = true);
    await _scanner.stop();

    try {
      final a = await ref.read(marcarAsistenciaProvider).porQr(valor);
      if (mounted) await _mostrarResultado(a);
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.error_outline, size: 40),
          title: const Text('No se pudo registrar'),
          content: Text(mensajeDeError(e)),
          actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Reintentar'))],
        ),
      );
      if (mounted) {
        setState(() => _procesando = false);
        await _scanner.start();
      }
    }
  }

  Future<void> _mostrarResultado(Asistencia a) {
    final charla = ref.read(charlaPorIdProvider(a.charlaId));
    final (icono, titulo, detalle) = switch ((a.syncStatus, a.estado)) {
      (SyncStatus.sincronizado, EstadoAsistencia.validado) => (
        Icons.verified,
        '¡Asistencia validada!',
        'Tu asistencia fue registrada y validada en el servidor.',
      ),
      (SyncStatus.pendiente, _) => (
        Icons.cloud_off,
        'Asistencia guardada',
        'No hay conexión en este momento. Tu asistencia quedó guardada en el dispositivo '
            'y se validará automáticamente cuando vuelvas a tener Internet.',
      ),
      _ => (Icons.error_outline, 'Registro rechazado', a.errorSync ?? 'El servidor rechazó el código QR.'),
    };
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(icono, size: 48),
        title: Text(titulo),
        content: Text('${charla?.titulo ?? a.charlaId}\n\n$detalle'),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Aceptar'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ancho = MediaQuery.sizeOf(context).shortestSide * .7;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Escanear QR de la charla'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Linterna',
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _scanner.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: _scanner,
            onDetect: _alDetectar,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No se pudo acceder a la cámara.\nOtorga el permiso de cámara a la app.\n(${error.errorCode.name})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: Container(
              width: ancho,
              height: ancho,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          Positioned(
            bottom: 48,
            left: 24,
            right: 24,
            child: _procesando
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : const Text(
                    'Apunta la cámara al código QR que muestra el ponente',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
          ),
        ],
      ),
    );
  }
}
