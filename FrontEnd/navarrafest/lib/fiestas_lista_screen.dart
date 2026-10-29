import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:navarrafest/services/api_service.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'settings_screen.dart';

import 'fiestas_mapa_screen.dart';

import 'fiesta_item.dart';
import 'fiesta_card.dart';
import 'municipio_item.dart';

class ListaFiestasScreen extends StatefulWidget {
  const ListaFiestasScreen({super.key});

  @override
  State<ListaFiestasScreen> createState() => _ListaFiestasScreenState();
}

class _ListaFiestasScreenState extends State<ListaFiestasScreen> {
  DateTime _fechaSeleccionada = DateTime.now();

  static const String baseUrl = 'https://navafest.onrender.com/fiestas';

  List<FiestaItem> _fiestasReales = []; // fiestas del día seleccionado
  List<MunicipioItem> _municipios = []; // todos los municipios (para el mapa)
  List<FiestaItem> _todasLasFiestas = []; // fiestas de cualquier fecha (mapa)
  bool _errorMunicipios = false;
  bool _cargando = false;
  String? _error;
  bool _vistaMapa = false; // false = lista, true = mapa

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null);
    _cargarFiestasPorFecha(_fechaSeleccionada);
    _cargarMunicipios(); // no depende de la fecha: se carga una sola vez
    _cargarTodasLasFiestas();
  }

  // Todas las fiestas (sin filtrar por fecha): solo se usan para mostrar, en un
  // municipio sin fiesta el día elegido, cuándo son sus fiestas.
  Future<void> _cargarTodasLasFiestas() async {
    final datos = await ApiService.obtenerTodasLasFiestas();
    if (!mounted || datos == null) return;
    setState(() {
      _todasLasFiestas = datos
          .map<FiestaItem>((j) => FiestaItem.fromJson(j))
          .toList();
    });
  }

  Future<void> _cargarMunicipios() async {
    final datos = await ApiService.obtenerMunicipios();
    if (!mounted) return;
    setState(() {
      if (datos == null) {
        _errorMunicipios = true;
      } else {
        _errorMunicipios = false;
        _municipios = datos
            .map<MunicipioItem>((j) => MunicipioItem.fromJson(j))
            .toList();
      }
    });
  }

  // Botón "Reintentar" del aviso de error del mapa
  void _reintentar() {
    if (_error != null) _cargarFiestasPorFecha(_fechaSeleccionada);
    if (_errorMunicipios) _cargarMunicipios();
  }

  Future<void> _cargarFiestasPorFecha(DateTime fecha) async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    String fechaFormatted = DateFormat('yyyy-MM-dd').format(fecha);

    try {
      // Preparamos las cabeceras incluyendo el token de sesión
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      if (Sesion.token != null && Sesion.token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${Sesion.token}';
      }

      final response = await http.get(
        Uri.parse('$baseUrl/?fecha=$fechaFormatted'),
        headers: headers, // <-- Añadimos las cabeceras con el token
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));

        // Parseamos todos los items recibidos de la API
        final listaTodas = data
            .map((item) => FiestaItem.fromJson(item))
            .toList();

        // Normalizamos la fecha seleccionada (solo año-mes-día sin hora)
        final fechaComprobar = DateTime(fecha.year, fecha.month, fecha.day);

        // FILTRO LOCAL: Nos quedamos solo con las fiestas vigentes en esa fecha
        final listaFiltrada = listaTodas.where((fiesta) {
          if (fiesta.fechaInicio.isEmpty || fiesta.fechaFin.isEmpty)
            return false;

          try {
            DateTime inicio = DateTime.parse(fiesta.fechaInicio);
            DateTime fin = DateTime.parse(fiesta.fechaFin);

            // Normalizamos las fechas a medianoche para comparar correctamente
            DateTime inicioDate = DateTime(
              inicio.year,
              inicio.month,
              inicio.day,
            );
            DateTime finDate = DateTime(fin.year, fin.month, fin.day);

            // Comprobamos si la fecha seleccionada está entre el inicio y el fin (ambos inclusive)
            return (fechaComprobar.isAfter(
                  inicioDate.subtract(const Duration(days: 1)),
                ) &&
                fechaComprobar.isBefore(finDate.add(const Duration(days: 1))));
          } catch (_) {
            return false;
          }
        }).toList();

        setState(() {
          _fiestasReales = listaFiltrada;
          _cargando = false;
        });
      } else {
        setState(() {
          _error = 'Error del servidor (${response.statusCode})';
          _cargando = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error de conexión con el servidor';
        _cargando = false;
      });
    }
  }

  // Redibuja la pantalla cuando cambia una fiesta (p. ej. al pulsar "Voy a ir")
  void _refrescar() {
    if (mounted) setState(() {});
  }

  // El mapa se queda siempre en pantalla (también mientras carga) para no
  // perder el zoom y la posición al cambiar de fecha.
  Widget _construirMapa() {
    final mensajeError =
        _error ??
        (_errorMunicipios ? 'No se pudieron cargar los municipios' : null);

    return Stack(
      children: [
        FiestasMapaView(
          municipios: _municipios,
          fiestas: _fiestasReales, // solo las del día seleccionado
          todasLasFiestas: _todasLasFiestas,
          dia: _fechaSeleccionada,
          onChanged: _refrescar,
        ),
        if (_cargando)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LinearProgressIndicator(color: Color(0xFFE51400)),
          ),
        if (mensajeError != null)
          Positioned(
            top: 68,
            left: 12,
            right: 12,
            child: Material(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        mensajeError,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _reintentar,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? seleccionada = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime(2028, 12, 31),
      locale: const Locale('es', 'ES'),
    );
    if (seleccionada != null) {
      setState(() {
        _fechaSeleccionada = seleccionada;
      });
      _cargarFiestasPorFecha(seleccionada);
    }
  }

  @override
  Widget build(BuildContext context) {
    String fechaFormateada = DateFormat('dd/MM/yyyy')
        .format(_fechaSeleccionada);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'NavaFest',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: const Color(0xFFE51400),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white),
            onPressed: () {
              List<Map<String, String>> confirmadas = _fiestasReales
                  .where((f) => f.asistire)
                  .map(
                    (f) => {
                      'nombre': '${f.nombreFiesta} (${f.nombreMunicipio})',
                      'fecha': f.rangoFechasFormateado,
                    },
                  )
                  .toList();

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      AjustesScreen(fiestasConfirmadas: confirmadas),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16.0),
            color: Colors.grey.shade100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Fecha seleccionada: $fechaFormateada',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.calendar_month, color: Color(0xFF00188D)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFAD9D5),
                          foregroundColor: const Color(0xFFAE4132),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () => _seleccionarFecha(context),
                        child: const Text(
                          'Seleccionar Fecha',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Municipios con fiestas (${_fiestasReales.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: _vistaMapa
                ? _construirMapa()
                : _cargando
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFE51400)),
                  )
                : _error != null
                ? Center(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : _fiestasReales.isEmpty
                ? const Center(
                    child: Text(
                      'No hay festividades registradas para esta fecha.',
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 8.0,
                    ),
                    itemCount: _fiestasReales.length,
                    itemBuilder: (context, index) {
                      return FiestaCard(
                        fiesta: _fiestasReales[index],
                        dia: _fechaSeleccionada,
                        onChanged: _refrescar,
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SizedBox(
              width: double.infinity,
              height: 45,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFAD9D5),
                  foregroundColor: const Color(0xFFAE4132),
                  side: const BorderSide(color: Color(0xFFAE4132)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: Icon(_vistaMapa ? Icons.list : Icons.map),
                label: Text(
                  _vistaMapa ? 'Cambiar Vista (Lista)' : 'Cambiar Vista (Mapa)',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                onPressed: () => setState(() => _vistaMapa = !_vistaMapa),
              ),
            ),
          ),
        ],
      ),
    );
  }
}