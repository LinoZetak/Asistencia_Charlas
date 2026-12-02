import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import '../../../../core/errors/app_exception.dart';
import '../../../charlas/presentation/providers/charlas_providers.dart';
import '../../domain/entities/asistencia.dart';
import '../providers/asistencia_providers.dart';

/// Alternativa de contingencia: subir foto o PDF como comprobante de asistencia.
class SubirComprobantePage extends ConsumerStatefulWidget {
  const SubirComprobantePage({super.key, required this.charlaId});
  final String charlaId;

  @override
  ConsumerState<SubirComprobantePage> createState() => _SubirComprobantePageState();
}

class _SubirComprobantePageState extends ConsumerState<SubirComprobantePage> {
  Uint8List? _bytes;
  String? _extension;
  String? _nombre;
  bool _enviando = false;

  bool get _esPdf => _extension == 'pdf';

  Future<void> _tomarFoto() async {
    final foto = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70, maxWidth: 1600);
    if (foto == null) return;
    _usarArchivo(await foto.readAsBytes(), foto.name);
  }

  Future<void> _elegirArchivo() async {
    final archivo = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (archivo == null) return;
    _usarArchivo(await archivo.xFile.readAsBytes(), archivo.name);
  }

  void _usarArchivo(Uint8List bytes, String nombre) => setState(() {
    _bytes = bytes;
    _nombre = nombre;
    _extension = p.extension(nombre).replaceFirst('.', '').toLowerCase();
  });

  Future<void> _enviar() async {
    setState(() => _enviando = true);
    try {
      final a = await ref
          .read(marcarAsistenciaProvider)
          .porComprobante(charlaId: widget.charlaId, bytes: _bytes!, extension: _extension!);
      if (!mounted) return;
      final texto = switch (a.syncStatus) {
        SyncStatus.sincronizado => 'Comprobante enviado. El ponente lo revisará.',
        SyncStatus.pendiente => 'Sin conexión: el comprobante se enviará al recuperar Internet.',
        SyncStatus.error => a.errorSync ?? 'El servidor rechazó el comprobante.',
      };
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));
      context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensajeDeError(e))));
      }
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final charla = ref.watch(charlaPorIdProvider(widget.charlaId));
    final tema = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Subir comprobante')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(charla?.titulo ?? widget.charlaId, style: tema.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'Adjunta una foto tuya en la charla, la constancia física o un resumen en PDF. '
            'Quedará "En revisión" hasta que el ponente lo valide.',
            style: tema.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Container(
              decoration: BoxDecoration(
                color: tema.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: _bytes == null
                  ? Icon(Icons.image_outlined, size: 64, color: tema.colorScheme.outline)
                  : _esPdf
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.picture_as_pdf, size: 64, color: Colors.red),
                        const SizedBox(height: 8),
                        Text(_nombre ?? 'documento.pdf'),
                      ],
                    )
                  : Image.memory(_bytes!, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _enviando ? null : _tomarFoto,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: const Text('Tomar foto'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _enviando ? null : _elegirArchivo,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Imagen / PDF'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _bytes == null || _enviando ? null : _enviar,
            icon: _enviando
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send),
            label: const Text('Enviar comprobante'),
          ),
        ],
      ),
    );
  }
}
