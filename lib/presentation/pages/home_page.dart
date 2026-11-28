import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/panel_notifier.dart';
import 'ajustes_page.dart';
import 'calendario_page.dart';
import 'formulario_page.dart';
import 'hoy_page.dart';
import 'lista_page.dart';
import 'tablero_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _indice = 0;

  static const _paginas = <Widget>[HoyPage(), CalendarioPage(), ListaPage(), TableroPage()];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final estado = context.read<PanelNotifier>();
      estado.cargarPreferencias();
      estado.cargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<PanelNotifier>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pendientes'),
        actions: [
          IconButton(
            icon: Icon(estado.compacto ? Icons.view_agenda : Icons.view_agenda_outlined),
            tooltip: 'Modo compacto',
            onPressed: estado.alternarCompacto,
          ),
          IconButton(icon: const Icon(Icons.refresh), tooltip: 'Actualizar', onPressed: estado.cargar),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Ajustes',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AjustesPage())),
          ),
        ],
        bottom: estado.cargando ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator()) : null,
      ),
      body: Column(
        children: [
          if (estado.mostrandoCopia)
            const MaterialBanner(
              content: Text('Sin conexión: se muestra la última copia guardada. Los cambios necesitan conexión.'),
              leading: Icon(Icons.cloud_off),
              actions: [SizedBox.shrink()],
            ),
          if (estado.error != null)
            MaterialBanner(
              content: Text(estado.error!),
              actions: [TextButton(onPressed: estado.limpiarError, child: const Text('Cerrar'))],
            ),
          Expanded(
            child: estado.panel == null && !estado.cargando
                ? const Center(child: Text('Sin datos. Revisa Ajustes y actualiza.'))
                : _paginas[_indice],
          ),
        ],
      ),
      floatingActionButton: estado.panel == null
          ? null
          : FloatingActionButton(
              onPressed: () =>
                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FormularioPage())),
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indice,
        onDestinationSelected: (i) => setState(() => _indice = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Hoy'),
          NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Calendario'),
          NavigationDestination(icon: Icon(Icons.list), label: 'Lista'),
          NavigationDestination(icon: Icon(Icons.view_kanban), label: 'Tablero'),
        ],
      ),
    );
  }
}
