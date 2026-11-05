import 'package:flutter/material.dart';
import 'package:navarrafest/services/admin_service.dart';
import 'package:navarrafest/services/api_service.dart';

import 'admin_screen.dart';

String _formatoFecha(String iso) => fechaVer(DateTime.parse(iso));

class AdminFiestasScreen extends StatefulWidget {
  const AdminFiestasScreen({super.key});

  @override
  State<AdminFiestasScreen> createState() => _AdminFiestasScreenState();
}

class _AdminFiestasScreenState extends State<AdminFiestasScreen> {
  List<dynamic> _fiestas = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final r = await AdminService.listarFiestas();
    if (!mounted) return;
    setState(() {
      _cargando = false;
      if (r.ok) {
        _fiestas = r.datos;
      } else {
        _error = r.error;
      }
    });
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? fiesta]) async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => FormularioFiestaScreen(fiesta: fiesta)),
    );
    if (guardado == true) _cargar();
  }

  Future<void> _borrar(Map<String, dynamic> f) async {
    final seguro = await confirmarBorrado(
      context,
      '¿Borrar ${f['nombre_fiesta']}?',
      'Se desapuntará a todos los usuarios. No se puede deshacer.',
    );
    if (!seguro) return;

    final r = await AdminService.borrarFiesta(f['id_fiesta']);
    if (!mounted) return;
    if (r.ok) {
      mostrarAviso(
        context,
        'Fiesta borrada (${r.datos['asistencias_borradas']} asistencias borradas)',
      );
      _cargar();
    } else {
      mostrarAviso(context, r.error!, ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fiestas'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red.shade800,
        onPressed: () => _abrirFormulario(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator(color: Colors.red));
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.red)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _fiestas.length,
      itemBuilder: (context, i) {
        final f = _fiestas[i];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: Icon(Icons.celebration, color: Colors.red.shade800),
            title: Text(
              f['nombre_fiesta'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '${f['municipio']['nombre_municipio']}\n'
              '${_formatoFecha(f['fecha_inicio'])} - ${_formatoFecha(f['fecha_fin'])}'
              ' · ${f['num_asistentes']} asistencias',
            ),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (opcion) {
                if (opcion == 'editar') {
                  _abrirFormulario(f);
                } else {
                  _borrar(f);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'editar', child: Text('Editar')),
                PopupMenuItem(
                  value: 'borrar',
                  child: Text('Borrar', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class FormularioFiestaScreen extends StatefulWidget {
  final Map<String, dynamic>? fiesta;
  const FormularioFiestaScreen({super.key, this.fiesta});

  @override
  State<FormularioFiestaScreen> createState() => _FormularioFiestaScreenState();
}

class _FormularioFiestaScreenState extends State<FormularioFiestaScreen> {
  final _nombreCtrl = TextEditingController();
  List<dynamic> _municipios = [];
  int? _idMunicipio;
  DateTime? _inicio;
  DateTime? _fin;
  bool _cargando = true;
  bool _guardando = false;

  bool get _esNueva => widget.fiesta == null;

  @override
  void initState() {
    super.initState();
    final f = widget.fiesta;
    if (f != null) {
      _nombreCtrl.text = f['nombre_fiesta'] ?? '';
      _inicio = DateTime.parse(f['fecha_inicio']);
      _fin = DateTime.parse(f['fecha_fin']);
    }
    _cargarMunicipios();
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    super.dispose();
  }

  Future<void> _cargarMunicipios() async {
    final lista = await ApiService.obtenerMunicipios() ?? [];
    lista.sort(
      (a, b) => a['nombre_municipio'].toString().compareTo(
        b['nombre_municipio'].toString(),
      ),
    );
    if (!mounted) return;

    final idActual = widget.fiesta?['municipio']?['id_municipio'];
    setState(() {
      _municipios = lista;
      if (lista.any((m) => m['id_municipio'] == idActual)) {
        _idMunicipio = idActual;
      }
      _cargando = false;
    });
  }

  Future<void> _elegirFecha(bool esInicio) async {
    final actual = esInicio ? _inicio : (_fin ?? _inicio);
    final f = await showDatePicker(
      context: context,
      initialDate: actual ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (f == null) return;
    setState(() {
      if (esInicio) {
        _inicio = f;
      } else {
        _fin = f;
      }
    });
  }

  Future<void> _guardar() async {
    final nombre = _nombreCtrl.text.trim();
    if (_idMunicipio == null ||
        nombre.isEmpty ||
        _inicio == null ||
        _fin == null) {
      mostrarAviso(context, 'Rellena todos los campos', ok: false);
      return;
    }
    if (_fin!.isBefore(_inicio!)) {
      mostrarAviso(
        context,
        'La fecha de fin no puede ser anterior a la de inicio',
        ok: false,
      );
      return;
    }

    final datos = {
      'id_municipio': _idMunicipio,
      'nombre_fiesta': nombre,
      'fecha_inicio': fechaApi(_inicio!),
      'fecha_fin': fechaApi(_fin!),
    };

    setState(() => _guardando = true);
    final r = _esNueva
        ? await AdminService.crearFiesta(datos)
        : await AdminService.editarFiesta(widget.fiesta!['id_fiesta'], datos);
    if (!mounted) return;
    setState(() => _guardando = false);

    if (!r.ok) {
      mostrarAviso(context, r.error!, ok: false);
      return;
    }

    if (_esNueva) {
      mostrarAviso(context, 'Fiesta creada');
    } else {
      final borradas = r.datos['asistencias_borradas'] ?? 0;
      mostrarAviso(
        context,
        borradas > 0
            ? 'Fiesta actualizada. Se han borrado $borradas asistencias fuera de las nuevas fechas'
            : 'Fiesta actualizada',
      );
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esNueva ? 'Nueva fiesta' : 'Editar fiesta'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator(color: Colors.red))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _nombreCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la fiesta',
                    prefixIcon: Icon(Icons.celebration),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _idMunicipio,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Municipio',
                    prefixIcon: Icon(Icons.location_city),
                  ),
                  items: _municipios
                      .map(
                        (m) => DropdownMenuItem<int>(
                          value: m['id_municipio'],
                          child: Text(m['nombre_municipio']),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _idMunicipio = v),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(
                    _inicio == null
                        ? 'Fecha de inicio'
                        : 'Inicio: ${fechaVer(_inicio!)}',
                  ),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () => _elegirFecha(true),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_available),
                  title: Text(
                    _fin == null ? 'Fecha de fin' : 'Fin: ${fechaVer(_fin!)}',
                  ),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () => _elegirFecha(false),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: _guardando ? null : _guardar,
                  child: Text(
                    _guardando ? 'Guardando...' : 'Guardar',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
