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

  @override
  Widget build(BuildContext context) {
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
            segments: [for (final p in Persona.values) ButtonSegment(value: p, label: Text('Soy ${p.nombre}'))],
            selected: {_yo},
            onSelectionChanged: (s) => setState(() => _yo = s.first),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _guardar, child: const Text('Guardar y conectar')),
        ],
      ),
    );
  }
}
