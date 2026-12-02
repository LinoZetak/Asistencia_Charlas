import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/formatos.dart';
import '../../../feriados/presentation/widgets/aviso_feriado.dart';
import '../../domain/entities/charla.dart';
import '../providers/charlas_providers.dart';

/// Crear (charlaId == null) o editar una charla.
class CharlaFormPage extends ConsumerStatefulWidget {
  const CharlaFormPage({super.key, this.charlaId});
  final String? charlaId;

  @override
  ConsumerState<CharlaFormPage> createState() => _CharlaFormPageState();
}

class _CharlaFormPageState extends ConsumerState<CharlaFormPage> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _titulo, _ponente, _area, _lugar, _descripcion, _duracion;
  DateTime _fecha = DateTime.now();
  TimeOfDay _hora = const TimeOfDay(hour: 10, minute: 0);
  bool _guardando = false;
  Charla? _original;

  bool get _editando => widget.charlaId != null;

  @override
  void initState() {
    super.initState();
    final c = widget.charlaId == null ? null : ref.read(charlaPorIdProvider(widget.charlaId!));
    _original = c;
    _titulo = TextEditingController(text: c?.titulo);
    _ponente = TextEditingController(text: c?.ponente);
    _area = TextEditingController(text: c?.area);
    _lugar = TextEditingController(text: c?.lugar ?? 'Auditorio de Ingeniería Informática');
    _descripcion = TextEditingController(text: c?.descripcion);
    _duracion = TextEditingController(text: c == null ? '2' : c.duracionHoras.toString());
    if (c != null) {
      _fecha = c.fecha;
      final p = c.horaInicio.split(':');
      _hora = TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
    }
  }

  @override
  void dispose() {
    for (final c in [_titulo, _ponente, _area, _lugar, _descripcion, _duracion]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    final charla = Charla(
      id: _original?.id ?? 'CC-${const Uuid().v4().substring(0, 8).toUpperCase()}',
      titulo: _titulo.text.trim(),
      ponente: _ponente.text.trim(),
      area: _area.text.trim(),
      fecha: DateTime(_fecha.year, _fecha.month, _fecha.day),
      horaInicio: '${_hora.hour.toString().padLeft(2, '0')}:${_hora.minute.toString().padLeft(2, '0')}',
      duracionHoras: double.parse(_duracion.text.replaceAll(',', '.')),
      lugar: _lugar.text.trim(),
      descripcion: _descripcion.text.trim(),
    );
    try {
      await ref.read(charlasProvider.notifier).guardar(charla);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_editando ? 'Charla actualizada' : 'Charla creada')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar: ${mensajeDeError(e)}')),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  String? _requerido(String? v) => (v ?? '').trim().isEmpty ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    final areas = ref.watch(areasProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar charla' : 'Nueva charla')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titulo,
              decoration: const InputDecoration(labelText: 'Título'),
              textCapitalization: TextCapitalization.sentences,
              validator: _requerido,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ponente,
              decoration: const InputDecoration(labelText: 'Ponente'),
              textCapitalization: TextCapitalization.words,
              validator: _requerido,
            ),
            const SizedBox(height: 12),
            Autocomplete<String>(
              initialValue: TextEditingValue(text: _area.text),
              optionsBuilder: (v) => areas.where((a) => a.toLowerCase().contains(v.text.toLowerCase())),
              onSelected: (a) => _area.text = a,
              fieldViewBuilder: (context, ctrl, foco, onSubmit) => TextFormField(
                controller: ctrl,
                focusNode: foco,
                decoration: const InputDecoration(labelText: 'Área', helperText: 'Ej.: Inteligencia Artificial'),
                onChanged: (v) => _area.text = v,
                validator: _requerido,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Selector(
                    etiqueta: 'Fecha',
                    valor: formatoFechaCorta(_fecha),
                    icono: Icons.event,
                    onTap: () async {
                      final f = await showDatePicker(
                        context: context,
                        initialDate: _fecha,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2030),
                      );
                      if (f != null) setState(() => _fecha = f);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Selector(
                    etiqueta: 'Hora de inicio',
                    valor: _hora.format(context),
                    icono: Icons.schedule,
                    onTap: () async {
                      final h = await showTimePicker(context: context, initialTime: _hora);
                      if (h != null) setState(() => _hora = h);
                    },
                  ),
                ),
              ],
            ),
            AvisoFeriado(
              fecha: _fecha,
              mensaje: 'Verifica que el local esté disponible y que los estudiantes puedan asistir.',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _duracion,
              decoration: const InputDecoration(labelText: 'Duración (horas)', suffixText: 'h'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = double.tryParse((v ?? '').replaceAll(',', '.'));
                return n == null || n <= 0 || n > 12 ? 'Ingresa un número entre 0.5 y 12' : null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(controller: _lugar, decoration: const InputDecoration(labelText: 'Lugar'), validator: _requerido),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descripcion,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: _guardando
                  ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_editando ? 'Guardar cambios' : 'Crear charla'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Selector extends StatelessWidget {
  const _Selector({required this.etiqueta, required this.valor, required this.icono, required this.onTap});
  final String etiqueta;
  final String valor;
  final IconData icono;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(labelText: etiqueta, prefixIcon: Icon(icono)),
          child: Text(valor),
        ),
      );
}
