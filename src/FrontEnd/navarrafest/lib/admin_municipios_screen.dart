import 'package:flutter/material.dart';
import 'package:navarrafest/services/admin_service.dart';

import 'admin_screen.dart';

String _normalizarTexto(String texto) {
  const origen = 'áàäâéèëêíìïîóòöôúùüûñ';
  const destino = 'aaaaeeeeiiiioooouuuun';
  var resultado = texto.toLowerCase();
  for (var i = 0; i < origen.length; i++) {
    resultado = resultado.replaceAll(origen[i], destino[i]);
  }
  return resultado;
}

class AdminMunicipiosScreen extends StatefulWidget {
  const AdminMunicipiosScreen({super.key});

  @override
  State<AdminMunicipiosScreen> createState() => _AdminMunicipiosScreenState();
}

class _AdminMunicipiosScreenState extends State<AdminMunicipiosScreen> {
  final TextEditingController _busquedaCtrl = TextEditingController();
  List<dynamic> _municipios = [];
  String _filtro = '';
  bool _cargando = true;
  String? _error;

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

  List<dynamic> get _municipiosFiltrados {
    if (_filtro.isEmpty) return _municipios;
    return _municipios.where((m) {
      final nombre = _normalizarTexto((m['nombre_municipio'] ?? '').toString());
      return nombre.contains(_filtro);
    }).toList();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final r = await AdminService.listarMunicipios();
    if (!mounted) return;

    if (r.ok && r.datos is List) {
      final lista = List<dynamic>.from(r.datos);
      lista.sort(
        (a, b) =>
            _normalizarTexto(a['nombre_municipio'].toString())
                .compareTo(_normalizarTexto(b['nombre_municipio'].toString())),
      );
      setState(() {
        _municipios = lista;
        _cargando = false;
      });
    } else {
      setState(() {
        _error = r.error ?? 'No se pudieron cargar los municipios';
        _cargando = false;
      });
    }
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? municipio]) async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormularioMunicipioScreen(municipio: municipio),
      ),
    );
    if (guardado == true) _cargar();
  }

  Future<void> _borrar(Map<String, dynamic> m) async {
    final seguro = await confirmarBorrado(
      context,
      '¿Borrar ${m['nombre_municipio']}?',
      'Puede afectar a las fiestas asociadas a este municipio. No se puede deshacer.',
    );
    if (!seguro) return;

    final r = await AdminService.borrarMunicipio(m['id_municipio']);
    if (!mounted) return;
    if (r.ok) {
      mostrarAviso(context, 'Municipio eliminado');
      _cargar();
    } else {
      mostrarAviso(context, r.error ?? 'Error al borrar municipio', ok: false);
    }
  }

  Widget _construirBuscador() {
    final tieneTexto = _busquedaCtrl.text.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: TextField(
        controller: _busquedaCtrl,
        decoration: InputDecoration(
          hintText: 'Buscar municipio...',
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
                ' • Admin • Municipios',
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
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Nuevo municipio',
            maxLines: 1,
            softWrap: false,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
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

    final lista = _municipiosFiltrados;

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
                              : Icons.location_city_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 12),
                        Flexible(
                          child: Text(
                            _filtro.isNotEmpty
                                ? 'No se encontraron municipios con "${_busquedaCtrl.text.trim()}"'
                                : 'No hay municipios registrados',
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
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
                  itemCount: lista.length,
                  itemBuilder: (context, i) {
                    final m = lista[i];
                    final lat = m['latitud'];
                    final lon = m['longitud'];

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
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.location_city_rounded,
                                  color: Colors.red.shade800,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      m['nombre_municipio']?.toString() ?? '',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    if (lat != null && lon != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'Lat: $lat · Lon: $lon',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert_rounded,
                                  color: Colors.grey,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                onSelected: (opcion) {
                                  if (opcion == 'editar') {
                                    _abrirFormulario(m);
                                  } else {
                                    _borrar(m);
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

class FormularioMunicipioScreen extends StatefulWidget {
  final Map<String, dynamic>? municipio;
  const FormularioMunicipioScreen({super.key, this.municipio});

  @override
  State<FormularioMunicipioScreen> createState() =>
      _FormularioMunicipioScreenState();
}

class _FormularioMunicipioScreenState extends State<FormularioMunicipioScreen> {
  final _nombreCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lonCtrl = TextEditingController();
  bool _guardando = false;

  bool get _esNuevo => widget.municipio == null;

  @override
  void initState() {
    super.initState();
    final m = widget.municipio;
    if (m != null) {
      _nombreCtrl.text = m['nombre_municipio']?.toString() ?? '';
      if (m['latitud'] != null) _latCtrl.text = m['latitud'].toString();
      if (m['longitud'] != null) _lonCtrl.text = m['longitud'].toString();
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _latCtrl.dispose();
    _lonCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isEmpty) {
      mostrarAviso(context, 'Introduce el nombre del municipio', ok: false);
      return;
    }

    final datos = <String, dynamic>{'nombre_municipio': nombre};

    if (_latCtrl.text.trim().isNotEmpty) {
      final lat = double.tryParse(_latCtrl.text.trim().replaceAll(',', '.'));
      if (lat == null) {
        mostrarAviso(context, 'Latitud no válida', ok: false);
        return;
      }
      datos['latitud'] = lat;
    }

    if (_lonCtrl.text.trim().isNotEmpty) {
      final lon = double.tryParse(_lonCtrl.text.trim().replaceAll(',', '.'));
      if (lon == null) {
        mostrarAviso(context, 'Longitud no válida', ok: false);
        return;
      }
      datos['longitud'] = lon;
    }

    setState(() => _guardando = true);
    final r = _esNuevo
        ? await AdminService.crearMunicipio(datos)
        : await AdminService.editarMunicipio(
            widget.municipio!['id_municipio'],
            datos,
          );
    if (!mounted) return;
    setState(() => _guardando = false);

    if (r.ok) {
      mostrarAviso(
        context,
        _esNuevo ? 'Municipio creado' : 'Municipio actualizado',
      );
      Navigator.pop(context, true);
    } else {
      mostrarAviso(context, r.error ?? 'Error al guardar municipio', ok: false);
    }
  }

  Widget _campo(
    TextEditingController c,
    String label,
    IconData icono, {
    TextInputType tipoTeclado = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        keyboardType: tipoTeclado,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icono, color: Colors.red.shade800, size: 20),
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
            borderSide: BorderSide(color: Colors.red.shade800, width: 1.5),
          ),
        ),
      ),
    );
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
                _esNuevo
                    ? ' • Admin • Nuevo Municipio'
                    : ' • Admin • Editar Municipio',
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
      body: Center(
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
                    Icons.location_city_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: Text(
                    _esNuevo ? 'Nuevo municipio' : 'Editar municipio',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Flexible(
                  child: Text(
                    _esNuevo
                        ? 'Añade una localidad a la base de datos'
                        : 'Modifica los datos de la localidad',
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 24),
                _campo(
                  _nombreCtrl,
                  'Nombre del municipio',
                  Icons.location_city_rounded,
                ),
                _campo(
                  _latCtrl,
                  'Latitud (opcional)',
                  Icons.my_location_rounded,
                  tipoTeclado: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                ),
                _campo(
                  _lonCtrl,
                  'Longitud (opcional)',
                  Icons.explore_rounded,
                  tipoTeclado: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                ),
                const SizedBox(height: 8),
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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _guardando ? 'Guardando...' : 'Guardar',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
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
