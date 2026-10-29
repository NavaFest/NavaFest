import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:table_calendar/table_calendar.dart'; // NECESARIO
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

  List<FiestaItem> _todasLasFiestas = [];
  List<FiestaItem> _fiestasReales = [];
  List<MunicipioItem> _municipios = [];
  Set<DateTime> _diasConFiesta = {}; // Días que pintaremos de verde
  
  bool _errorMunicipios = false;
  bool _cargando = true;
  String? _error;
  bool _vistaMapa = false;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null);
    _cargarTodasLasFiestas(); // Descargamos todas al inicio
    _cargarMunicipios();
  }

  Future<void> _cargarMunicipios() async {
    final datos = await ApiService.obtenerMunicipios();
    if (!mounted) return;
    setState(() {
      if (datos == null) {
        _errorMunicipios = true;
      } else {
        _errorMunicipios = false;
        _municipios = datos.map<MunicipioItem>((j) => MunicipioItem.fromJson(j)).toList();
      }
    });
  }

  void _reintentar() {
    if (_error != null) _cargarTodasLasFiestas();
    if (_errorMunicipios) _cargarMunicipios();
  }

  // 1. DESCARGA EL CATÁLOGO COMPLETO PARA PINTAR EL CALENDARIO
  Future<void> _cargarTodasLasFiestas() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      if (Sesion.token != null && Sesion.token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${Sesion.token}';
      }

      // GET /fiestas/ (Sin fecha, para bajarlas todas)
      final response = await http.get(Uri.parse('$baseUrl/'), headers: headers);

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        final listaTodas = data.map((item) => FiestaItem.fromJson(item)).toList();

        // Calculamos qué días tienen fiesta
        Set<DateTime> dias = {};
        for (var fiesta in listaTodas) {
          if (fiesta.fechaInicio.isNotEmpty && fiesta.fechaFin.isNotEmpty) {
            try {
              DateTime start = DateTime.parse(fiesta.fechaInicio);
              DateTime end = DateTime.parse(fiesta.fechaFin);
              start = DateTime(start.year, start.month, start.day);
              end = DateTime(end.year, end.month, end.day);
              
              for (int i = 0; i <= end.difference(start).inDays; i++) {
                dias.add(start.add(Duration(days: i)));
              }
            } catch (_) {}
          }
        }

        setState(() {
          _todasLasFiestas = listaTodas;
          _diasConFiesta = dias;
          _cargando = false;
        });
        
        // Filtramos para la fecha seleccionada inicial
        _filtrarFiestasPorDia(_fechaSeleccionada);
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

  // 2. FILTRA LA LISTA LOCALMENTE (Es instantáneo)
  void _filtrarFiestasPorDia(DateTime fecha) {
    final fechaComprobar = DateTime(fecha.year, fecha.month, fecha.day);
    
    final listaFiltrada = _todasLasFiestas.where((fiesta) {
      if (fiesta.fechaInicio.isEmpty || fiesta.fechaFin.isEmpty) return false;
      try {
        DateTime inicio = DateTime.parse(fiesta.fechaInicio);
        DateTime fin = DateTime.parse(fiesta.fechaFin);
        DateTime inicioDate = DateTime(inicio.year, inicio.month, inicio.day);
        DateTime finDate = DateTime(fin.year, fin.month, fin.day);
        
        return (fechaComprobar.isAfter(inicioDate.subtract(const Duration(days: 1))) &&
                fechaComprobar.isBefore(finDate.add(const Duration(days: 1))));
      } catch (_) {
        return false;
      }
    }).toList();

    setState(() {
      _fechaSeleccionada = fecha;
      _fiestasReales = listaFiltrada;
    });
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  // 3. TU BOTÓN AHORA ABRE ESTE CALENDARIO EMERGENTE
  Future<void> _seleccionarFecha(BuildContext context) async {
    DateTime focusedDay = _fechaSeleccionada;

    await showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Selecciona una fecha', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TableCalendar(
                  locale: 'es_ES',
                  firstDay: DateTime(2025, 1, 1),
                  lastDay: DateTime(2030, 12, 31),
                  focusedDay: focusedDay,
                  selectedDayPredicate: (day) => isSameDay(_fechaSeleccionada, day),
                  onDaySelected: (selectedDay, newFocusedDay) {
                    // Al tocar un día, cerramos el popup y actualizamos
                    Navigator.pop(context);
                    _filtrarFiestasPorDia(selectedDay);
                  },
                  onPageChanged: (newFocusedDay) {
                    focusedDay = newFocusedDay;
                  },
                  headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                  calendarStyle: const CalendarStyle(
                    selectedDecoration: BoxDecoration(color: Color(0xFFE51400), shape: BoxShape.circle),
                    todayDecoration: BoxDecoration(color: Color(0xFFFAD9D5), shape: BoxShape.circle),
                    todayTextStyle: TextStyle(color: Color(0xFFAE4132), fontWeight: FontWeight.bold),
                  ),
                  // AQUI DIBUJAMOS LOS CIRCULOS VERDES
                  calendarBuilders: CalendarBuilders(
                    defaultBuilder: (context, day, focusedDay) {
                      final normalizedDay = DateTime(day.year, day.month, day.day);
                      if (_diasConFiesta.contains(normalizedDay)) {
                        return Container(
                          margin: const EdgeInsets.all(6.0),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Colors.green, // <-- Círculo de fondo verde
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${day.day}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        );
                      }
                      return null; // Días sin fiesta se pintan normal
                    },
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _construirMapa() {
    final mensajeError = _error ?? (_errorMunicipios ? 'No se pudieron cargar los municipios' : null);

    return Stack(
      children: [
        FiestasMapaView(
          municipios: _municipios,
          fiestas: _fiestasReales, 
          dia: _fechaSeleccionada,
          onChanged: _refrescar,
        ),
        if (_cargando) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator(color: Color(0xFFE51400))),
        if (mensajeError != null)
          Positioned(
            top: 68, left: 12, right: 12,
            child: Material(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.only(left: 10, top: 2, bottom: 2),
                child: Row(
                  children: [
                    Expanded(child: Text(mensajeError, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                    TextButton(onPressed: _reintentar, child: const Text('Reintentar')),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    String fechaFormateada = DateFormat('dd/MM/yyyy').format(_fechaSeleccionada);
    return Scaffold(
      appBar: AppBar(
        title: const Text('NavaFest', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22)),
        backgroundColor: const Color(0xFFE51400),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AjustesScreen()));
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
                    Text('Fecha seleccionada: $fechaFormateada', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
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
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _seleccionarFecha(context),
                        child: const Text('Seleccionar Fecha', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Municipios con fiestas (${_fiestasReales.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            child: _vistaMapa
                ? _construirMapa()
                : _cargando
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFE51400)))
                : _error != null
                ? Center(child: Text(_error!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)))
                : _fiestasReales.isEmpty
                ? const Center(child: Text('No hay festividades registradas para esta fecha.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                icon: Icon(_vistaMapa ? Icons.list : Icons.map),
                label: Text(_vistaMapa ? 'Cambiar Vista (Lista)' : 'Cambiar Vista (Mapa)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: () => setState(() => _vistaMapa = !_vistaMapa),
              ),
            ),
          ),
        ],
      ),
    );
  }
}