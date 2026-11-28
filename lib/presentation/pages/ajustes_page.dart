import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/conexion.dart';
import '../../domain/entities/persona.dart';
import '../state/ajustes_notifier.dart';
import '../state/panel_notifier.dart';

class AjustesPage extends StatefulWidget {
  const AjustesPage({super.key});

  @override
  State<AjustesPage> createState() => _AjustesPageState();
}

class _AjustesPageState extends State<AjustesPage> {
  late final TextEditingController _url;
  late final TextEditingController _token;
  Persona _yo = Persona.mateo;
  final _nombreNuevo = TextEditingController();
  final _correoNuevo = TextEditingController();
  String _mensajePersonal = '';
  Persona? _porQuitar;

  @override
  void initState() {
    super.initState();
    final c = context.read<AjustesNotifier>().conexion;
    _url = TextEditingController(text: c?.url ?? '');
    _token = TextEditingController(text: c?.token ?? '');
    _yo = c?.yo ?? Persona.mateo;
  }

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    _nombreNuevo.dispose();
    _correoNuevo.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final url = _url.text.trim();
    final token = _token.text.trim();
    if (!url.startsWith('https://') || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Escribe la URL (https://…/exec) y el token.')));
      return;
    }
    final ajustes = context.read<AjustesNotifier>();
    final panel = context.read<PanelNotifier>();
    await ajustes.guardar(Conexion(url: url, token: token, yo: _yo));
    await panel.cargar();
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _agregarPersona() async {
    final panel = context.read<PanelNotifier>();
    setState(() => _mensajePersonal = 'Creando su pestaña…');
    final error = await panel.agregarPersona(_nombreNuevo.text, _correoNuevo.text);
    if (!mounted) return;
    setState(() {
      _mensajePersonal = error ?? 'Listo: ya aparece en el calendario.';
      if (error == null) {
        _nombreNuevo.clear();
        _correoNuevo.clear();
      }
    });
  }

  Future<void> _quitarPersona(Persona p) async {
    if (_porQuitar != p) {
      setState(() => _porQuitar = p); // primer toque: pide confirmar
      return;
    }
    final panel = context.read<PanelNotifier>();
    final error = await panel.quitarPersona(p);
    if (!mounted) return;
    setState(() {
      _porQuitar = null;
      _mensajePersonal = error ?? 'Se quitó a ${p.nombre}. Su pestaña sigue en la hoja.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final personas = context.watch<PanelNotifier>().personal.personas;
    final yoValido = personas.contains(_yo) ? _yo : personas.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'URL del panel (termina en /exec)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _token,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Token de la API', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          SegmentedButton<Persona>(
            segments: [for (final p in personas) ButtonSegment(value: p, label: Text(p.nombre))],
            selected: {yoValido},
            onSelectionChanged: (s) => setState(() => _yo = s.first),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _guardar, child: const Text('Guardar y conectar')),
          const Divider(height: 32),
          Text('Personal', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Text('Cada persona nueva tiene su propia pestaña en la hoja y su carril en el calendario.'),
          for (final p in personas)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(p.nombre),
              trailing: p.esBase
                  ? null
                  : TextButton(
                      onPressed: () => _quitarPersona(p),
                      child: Text(_porQuitar == p ? '¿Seguro?' : 'Quitar'),
                    ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _nombreNuevo,
            maxLength: 20,
            decoration: const InputDecoration(labelText: 'Nombre de la persona nueva', border: OutlineInputBorder()),
          ),
          TextField(
            controller: _correoNuevo,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Correo para sus avisos (opcional)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _agregarPersona, child: const Text('Agregar persona')),
          if (_mensajePersonal.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_mensajePersonal)),
        ],
      ),
    );
  }
}
