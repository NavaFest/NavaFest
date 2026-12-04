import 'package:flutter/material.dart';
import 'package:navarrafest/services/admin_service.dart';
import 'package:navarrafest/services/api_service.dart';

import 'admin_screen.dart';

String _formatoFecha(String iso) => fechaVer(DateTime.parse(iso));

String _normalizarTexto(String texto) {
  const origen = 'áàäâéèëêíìïîóòöôúùüûñ';
  const destino = 'aaaaeeeeiiiioooouuuun';
  var resultado = texto.toLowerCase();
  for (var i = 0; i < origen.length; i++) {
    resultado = resultado.replaceAll(origen[i], destino[i]);
  }
  return resultado;
}

class AdminFiestasScreen extends StatefulWidget {
  const AdminFiestasScreen({super.key});

  @override
  State<AdminFiestasScreen> createState() => _AdminFiestasScreenState();
}

class _AdminFiestasScreenState extends State<AdminFiestasScreen> {
  List<dynamic> _fiestas = [];
  bool _cargando = true;
  String? _error;
  final TextEditingController _busquedaCtrl = TextEditingController();
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _busquedaCtrl.addListener(() {
      setState(() => _filtro = _normalizarTexto(_busquedaCtrl.text.trim()));
    });
    _cargar();
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    super.dispose();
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

  List<dynamic> get _fiestasFiltradas {
    if (_filtro.isEmpty) return _fiestas;
    return _fiestas.where((f) {
      final nombreFiesta = _normalizarTexto(
        (f['nombre_fiesta'] ?? '').toString(),
      );
      final nombreMunicipio = _normalizarTexto(
        (f['municipio']?['nombre_municipio'] ?? '').toString(),
      );
      return nombreFiesta.contains(_filtro) ||
          nombreMunicipio.contains(_filtro);
    }).toList();
  }

  Widget _construirBuscador() {
    final tieneTexto = _busquedaCtrl.text.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: TextField(
        controller: _busquedaCtrl,
        decoration: InputDecoration(
          hintText: 'Buscar fiesta o municipio...',
          hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: Colors.red.shade800,
            size: 20,
          ),
          suffixIcon: tieneTexto
              ? IconButton(
                  icon: const Icon(
                    Icons.clear_rounded,
                    size: 20,
                    color: Colors.grey,
                  ),
                  tooltip: 'Limpiar',
                  onPressed: () => _busquedaCtrl.clear(),
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            vertical: 12,
            horizontal: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.red.shade800, width: 1.5),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'NavarraFest',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                ' • Admin • Fiestas',
                style: TextStyle(
                  fontWeight: FontWeight.w300,
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _cargar,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.celebration_rounded),
        label: const Text(
          'Nueva fiesta',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: () => _abrirFormulario(),
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando) {
      return Center(
        child: CircularProgressIndicator(color: Colors.red.shade800),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            _error!,
            style: TextStyle(color: Colors.red.shade700, fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final lista = _fiestasFiltradas;

    return Column(
      children: [
        _construirBuscador(),
        Expanded(
          child: lista.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _filtro.isNotEmpty
                              ? Icons.search_off_rounded
                              : Icons.celebration_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: Text(
                            _filtro.isNotEmpty
                                ? 'No se encontraron fiestas con "${_busquedaCtrl.text.trim()}"'
                                : 'No hay fiestas registradas',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                  itemCount: lista.length,
                  itemBuilder: (context, i) {
                    final f = lista[i];
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.celebration_rounded,
                              color: Colors.red.shade800,
                              size: 24,
                            ),
                          ),
                          title: Text(
                            f['nombre_fiesta'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.black87,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  f['municipio']['nombre_municipio'],
                                  style: TextStyle(
                                    color: Colors.grey.shade700,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_formatoFecha(f['fecha_inicio'])} - ${_formatoFecha(f['fecha_fin'])} · ${f['num_asistentes']} asistencias',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: Colors.grey,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            onSelected: (opcion) {
                              if (opcion == 'editar') {
                                _abrirFormulario(f);
                              } else {
                                _borrar(f);
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'editar',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.edit_rounded,
                                      size: 18,
                                      color: Colors.black54,
                                    ),
                                    SizedBox(width: 10),
                                    Flexible(child: Text('Editar')),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'borrar',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_rounded,
                                      size: 18,
                                      color: Colors.red,
                                    ),
                                    SizedBox(width: 10),
                                    Flexible(
                                      child: Text(
                                        'Borrar',
                                        style: TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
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
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.red.shade800,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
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
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'NavarraFest',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                _esNueva
                    ? ' • Admin • Nueva Fiesta'
                    : ' • Admin • Editar Fiesta',
                style: const TextStyle(
                  fontWeight: FontWeight.w300,
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: _cargando
          ? Center(child: CircularProgressIndicator(color: Colors.red.shade800))
          : Center(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade800,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.celebration_rounded,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _esNueva ? 'Nueva fiesta' : 'Editar fiesta',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _esNueva
                            ? 'Añade una nueva fiesta al calendario'
                            : 'Modifica los datos del evento',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      // Campo Nombre de la fiesta
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: TextField(
                          controller: _nombreCtrl,
                          decoration: InputDecoration(
                            labelText: 'Nombre de la fiesta',
                            prefixIcon: Icon(
                              Icons.celebration_rounded,
                              color: Colors.red.shade800,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.red.shade800,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Dropdown Municipio
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: DropdownButtonFormField<int>(
                          initialValue: _idMunicipio,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Municipio',
                            prefixIcon: Icon(
                              Icons.location_city_rounded,
                              color: Colors.red.shade800,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.red.shade800,
                                width: 1.5,
                              ),
                            ),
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
                      ),

                      // Selector Fecha de Inicio
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          leading: Icon(
                            Icons.event_rounded,
                            color: Colors.red.shade800,
                            size: 20,
                          ),
                          title: Text(
                            _inicio == null
                                ? 'Fecha de inicio'
                                : 'Inicio: ${fechaVer(_inicio!)}',
                            style: TextStyle(
                              color: _inicio == null
                                  ? Colors.grey.shade600
                                  : Colors.black87,
                              fontSize: 13,
                            ),
                          ),
                          trailing: Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: Colors.grey.shade600,
                          ),
                          onTap: () => _elegirFecha(true),
                        ),
                      ),

                      // Selector Fecha de Fin
                      Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          leading: Icon(
                            Icons.event_available_rounded,
                            color: Colors.red.shade800,
                            size: 20,
                          ),
                          title: Text(
                            _fin == null
                                ? 'Fecha de fin'
                                : 'Fin: ${fechaVer(_fin!)}',
                            style: TextStyle(
                              color: _fin == null
                                  ? Colors.grey.shade600
                                  : Colors.black87,
                              fontSize: 13,
                            ),
                          ),
                          trailing: Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: Colors.grey.shade600,
                          ),
                          onTap: () => _elegirFecha(false),
                        ),
                      ),

                      // Botón Guardar
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade800,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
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
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
