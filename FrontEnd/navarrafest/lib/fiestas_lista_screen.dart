import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:navarrafest/services/api_service.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'settings_screen.dart';

//import 'mapa_fiestas_screen.dart';

// Modelo de datos para las Fiestas
class FiestaItem {
  final int idFiesta;
  final String nombreFiesta;
  final String nombreMunicipio;
  final String fechaInicio;
  final String fechaFin;
  final double latitud;
  final double longitud;
  int numAsistentes;
  bool asistire;

  FiestaItem({
    required this.idFiesta,
    required this.nombreFiesta,
    required this.nombreMunicipio,
    required this.fechaInicio,
    required this.fechaFin,
    required this.latitud,
    required this.longitud,
    this.numAsistentes = 0,
    this.asistire = false,
  });

  // Mapea el JSON devuelto por tu Back-End
  factory FiestaItem.fromJson(Map<String, dynamic> json) {
    final municipio = json['municipio'] ?? {};

    // Formatear rango de fechas legible: e.g. "16/06 - 20/06/2027"
    String inicioFormateado = _formatearFecha(json['fecha_inicio'] ?? '');
    String finFormateado = _formatearFecha(json['fecha_fin'] ?? '');

    return FiestaItem(
      idFiesta: json['id_fiesta'] ?? 0,
      nombreFiesta: json['nombre_fiesta'] ?? 'Fiesta',
      nombreMunicipio: municipio['nombre_municipio'] ?? 'Municipio',
      fechaInicio: json['fecha_inicio'] ?? '',
      fechaFin: json['fecha_fin'] ?? '',
      // En tu JSON latitud/longitud vienen intercambiadas o en formato numérico
      latitud: (municipio['longitud'] as num?)?.toDouble() ?? 0.0,
      longitud: (municipio['latitud'] as num?)?.toDouble() ?? 0.0,
      numAsistentes: json['num_asistentes'] ?? 0,
      asistire: json['asistire'] ?? false,
    );
  }

  // Método helper para formatear fechas individuales o rangos
  static String _formatearFecha(String fechaStr) {
    if (fechaStr.isEmpty) return '';
    try {
      DateTime d = DateTime.parse(fechaStr);
      String dia = d.day.toString().padLeft(2, '0');
      String mes = d.month.toString().padLeft(2, '0');
      return '$dia/$mes/${d.year}';
    } catch (_) {
      return fechaStr;
    }
  }

  // Getter para obtener el rango formateado: "16/06/2027 - 20/06/2027"
  String get rangoFechasFormateado {
    if (fechaInicio.isEmpty || fechaFin.isEmpty) return '';

    String inicio = _formatearFecha(fechaInicio);
    String fin = _formatearFecha(fechaFin);

    if (inicio == fin) {
      return inicio; // Si la fiesta dura un solo día
    }
    return '$inicio - $fin';
  }
}

class ListaFiestasScreen extends StatefulWidget {
  const ListaFiestasScreen({super.key});

  @override
  State<ListaFiestasScreen> createState() => _ListaFiestasScreenState();
}

class _ListaFiestasScreenState extends State<ListaFiestasScreen> {
  DateTime _fechaSeleccionada = DateTime.now();
  String _filtroActivo = 'hoy';

  static const String baseUrl = 'https://navafest.onrender.com/fiestas';

  List<FiestaItem> _fiestasReales = [];
  bool _cargando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null);
    _cargarFiestasPorFecha(_fechaSeleccionada);
  }

  Future<void> _cargarFiestasPorFecha(DateTime fecha) async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    String fechaFormatted = DateFormat('yyyy-MM-dd').format(fecha);

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/?fecha=$fechaFormatted'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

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
        _filtroActivo = 'custom';
      });
      _cargarFiestasPorFecha(seleccionada);
    }
  }

  void _setFechaHoy() {
    final hoy = DateTime.now();
    setState(() {
      _fechaSeleccionada = hoy;
      _filtroActivo = 'hoy';
    });
    _cargarFiestasPorFecha(hoy);
  }

  void _setFechaManana() {
    final manana = DateTime.now().add(const Duration(days: 1));
    setState(() {
      _fechaSeleccionada = manana;
      _filtroActivo = 'manana';
    });
    _cargarFiestasPorFecha(manana);
  }

  void _setFechaEsteFinde() {
    DateTime now = DateTime.now();
    int diasHastaSabado = DateTime.saturday - now.weekday;
    final finde = now.add(
      Duration(days: diasHastaSabado < 0 ? 0 : diasHastaSabado),
    );
    setState(() {
      _fechaSeleccionada = finde;
      _filtroActivo = 'finde';
    });
    _cargarFiestasPorFecha(finde);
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildChip('Hoy', 'hoy', _setFechaHoy),
                    _buildChip('Mañana', 'manana', _setFechaManana),
                    _buildChip('Este Finde', 'finde', _setFechaEsteFinde),
                  ],
                ),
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
            child: _cargando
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
                      final fiesta = _fiestasReales[index];

                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: Colors.grey.shade300),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // FILA SUPERIOR: Nombre de la fiesta y Municipio
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Nombre de la fiesta (ej. San Fermines)
                                        Text(
                                          fiesta.nombreFiesta,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF111111),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        // Municipio con icono (ej. Pamplona)
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.location_on,
                                              size: 16,
                                              color: Color(0xFFE51400),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              fiesta.nombreMunicipio,
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.grey.shade800,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              // FECHAS CON EL AÑO (ej. 06/07/2027 - 14/07/2027)
                              Row(
                                children: [
                                  const Icon(
                                    Icons.event,
                                    size: 16,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    fiesta.rangoFechasFormateado,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),

                              // FILA INFERIOR: Asistentes y Botón
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.people_alt,
                                        size: 18,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${NumberFormat.decimalPattern('es').format(fiesta.numAsistentes)} acuden',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: fiesta.asistire
                                          ? Colors.green.shade700
                                          : const Color(0xFFE51400),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    icon: Icon(
                                      fiesta.asistire
                                          ? Icons.check
                                          : Icons.add_task,
                                      size: 18,
                                    ),
                                    label: Text(
                                      fiesta.asistire
                                          ? 'Confirmado'
                                          : 'Voy a ir',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                    onPressed: () async {
                                      final nuevoEstado = !fiesta.asistire;

                                      setState(() {
                                        fiesta.asistire = nuevoEstado;
                                        fiesta.numAsistentes += nuevoEstado
                                            ? 1
                                            : -1;
                                      });

                                      final ok = nuevoEstado
                                          ? await ApiService.confirmarAsistencia(
                                              fiesta.idFiesta,
                                            )
                                          : await ApiService.cancelarAsistencia(
                                              fiesta.idFiesta,
                                            );

                                      if (!ok && mounted) {
                                        setState(() {
                                          fiesta.asistire = !nuevoEstado;
                                          fiesta.numAsistentes += nuevoEstado
                                              ? -1
                                              : 1;
                                        });
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'No se pudo actualizar la asistencia',
                                                ),
                                              ),
                                            );
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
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
                icon: const Icon(Icons.map),
                label: const Text(
                  'Cambiar Vista (Mapa)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'El mapa interactivo se activará en el MVP 2',
                      ),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, String claveFiltro, VoidCallback onTap) {
    bool estaActivo = _filtroActivo == claveFiltro;

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: estaActivo ? const Color(0xFFE51400) : const Color(0xFFF8CECC),
          border: Border.all(
            color: estaActivo
                ? const Color(0xFFB20000)
                : const Color(0xFFB85450),
            width: estaActivo ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(8),
          boxShadow: estaActivo
              ? [
                  BoxShadow(
                    color: Colors.red.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: estaActivo ? Colors.white : const Color(0xFFB85450),
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
