import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'settings_screen.dart';

//import 'mapa_fiestas_screen.dart';

// Modelo de datos para las Fiestas
class FiestaItem {
  final String id;
  final String nombreMunicipio;
  final String rangoFechas;
  int numAsistentes;
  bool asistire;

  FiestaItem({
    required this.id,
    required this.nombreMunicipio,
    required this.rangoFechas,
    required this.numAsistentes,
    this.asistire = false,
  });
}

class ListaFiestasScreen extends StatefulWidget {
  const ListaFiestasScreen({Key? key}) : super(key: key);

  @override
  State<ListaFiestasScreen> createState() => _ListaFiestasScreenState();
}

class _ListaFiestasScreenState extends State<ListaFiestasScreen> {
  DateTime _fechaSeleccionada = DateTime.now();
  String _filtroActivo = 'hoy';

  // Listas persistentes en el estado para mantener las confirmaciones
  final List<FiestaItem> _fiestasHoy = [
    FiestaItem(
      id: '1',
      nombreMunicipio: 'Pamplona (San Fermín)',
      rangoFechas: 'Hoy en curso',
      numAsistentes: 999999,
    ),
    FiestaItem(
      id: '2',
      nombreMunicipio: 'Lesaka',
      rangoFechas: 'Hoy en curso',
      numAsistentes: 340,
    ),
  ];

  final List<FiestaItem> _fiestasManana = [
    FiestaItem(
      id: '3',
      nombreMunicipio: 'Estella / Lizarra',
      rangoFechas: 'Comienzan mañana',
      numAsistentes: 1250,
    ),
    FiestaItem(
      id: '4',
      nombreMunicipio: 'Tafalla',
      rangoFechas: 'Comienzan mañana',
      numAsistentes: 890,
    ),
  ];

  final List<FiestaItem> _fiestasFinde = [
    FiestaItem(
      id: '5',
      nombreMunicipio: 'Tudela',
      rangoFechas: 'Especial Fin de Semana',
      numAsistentes: 4500,
    ),
    FiestaItem(
      id: '6',
      nombreMunicipio: 'Olite',
      rangoFechas: 'Especial Fin de Semana',
      numAsistentes: 620,
    ),
    FiestaItem(
      id: '7',
      nombreMunicipio: 'Sangüesa',
      rangoFechas: 'Especial Fin de Semana',
      numAsistentes: 410,
    ),
  ];

  final List<FiestaItem> _fiestasCustom = [
    FiestaItem(
      id: '8',
      nombreMunicipio: 'Alsasua / Altsasu',
      rangoFechas: 'Fecha seleccionada',
      numAsistentes: 510,
    ),
  ];

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('es_ES', null);
  }

  // Devuelve la referencia a la lista persistente correspondiente
  List<FiestaItem> _obtenerFiestasSegunFecha() {
    if (_filtroActivo == 'hoy') {
      return _fiestasHoy;
    } else if (_filtroActivo == 'manana') {
      return _fiestasManana;
    } else if (_filtroActivo == 'finde') {
      return _fiestasFinde;
    } else {
      return _fiestasCustom;
    }
  }

  Future<void> _seleccionarFecha(BuildContext context) async {
    final DateTime? seleccionada = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2026, 1, 1),
      lastDate: DateTime(2026, 12, 31),
      locale: const Locale('es', 'ES'),
    );
    if (seleccionada != null) {
      setState(() {
        _fechaSeleccionada = seleccionada;
        _filtroActivo = 'custom';
      });
    }
  }

  void _setFechaHoy() {
    setState(() {
      _fechaSeleccionada = DateTime.now();
      _filtroActivo = 'hoy';
    });
  }

  void _setFechaManana() {
    setState(() {
      _fechaSeleccionada = DateTime.now().add(const Duration(days: 1));
      _filtroActivo = 'manana';
    });
  }

  void _setFechaEsteFinde() {
    DateTime now = DateTime.now();
    int diasHastaSabado = DateTime.saturday - now.weekday;
    setState(() {
      _fechaSeleccionada = now.add(
        Duration(days: diasHastaSabado < 0 ? 0 : diasHastaSabado),
      );
      _filtroActivo = 'finde';
    });
  }

  @override
  Widget build(BuildContext context) {
    String fechaFormateada = DateFormat('dd/MM/yyyy')
        .format(_fechaSeleccionada);
    List<FiestaItem> fiestasActuales = _obtenerFiestasSegunFecha();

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
              List<Map<String, String>> confirmadas = [];

              // Fechas calculadas en formato dd/MM/yyyy
              DateTime ahora = DateTime.now();
              String fechaHoy = DateFormat('dd/MM/yyyy').format(ahora);
              String fechaManana = DateFormat('dd/MM/yyyy')
                  .format(ahora.add(const Duration(days: 1)));

              // Cálculo del fin de semana (Sábado)
              int diasHastaSabado = DateTime.saturday - ahora.weekday;
              String fechaFinde = DateFormat('dd/MM/yyyy').format(
                ahora.add(
                  Duration(days: diasHastaSabado < 0 ? 0 : diasHastaSabado),
                ),
              );

              String fechaCustom = DateFormat('dd/MM/yyyy')
                  .format(_fechaSeleccionada);

              // Recopilar confirmaciones asignando la fecha correspondiente
              for (var f in _fiestasHoy) {
                if (f.asistire) {
                  confirmadas.add({
                    'nombre': f.nombreMunicipio,
                    'fecha': fechaHoy,
                  });
                }
              }
              for (var f in _fiestasManana) {
                if (f.asistire) {
                  confirmadas.add({
                    'nombre': f.nombreMunicipio,
                    'fecha': fechaManana,
                  });
                }
              }
              for (var f in _fiestasFinde) {
                if (f.asistire) {
                  confirmadas.add({
                    'nombre': f.nombreMunicipio,
                    'fecha': fechaFinde,
                  });
                }
              }
              for (var f in _fiestasCustom) {
                if (f.asistire) {
                  confirmadas.add({
                    'nombre': f.nombreMunicipio,
                    'fecha': fechaCustom,
                  });
                }
              }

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
                'Municipios con fiestas (${fiestasActuales.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              itemCount: fiestasActuales.length,
              itemBuilder: (context, index) {
                final fiesta = fiestasActuales[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fiesta.nombreMunicipio,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              fiesta.rangoFechas,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person,
                                  size: 16,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${NumberFormat.decimalPattern('es').format(fiesta.numAsistentes)} usuarios acuden',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: fiesta.asistire
                                ? Colors.green
                                : const Color(0xFFE51400),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              fiesta.asistire = !fiesta.asistire;
                              fiesta.numAsistentes += fiesta.asistire ? 1 : -1;
                            });
                          },
                          child: Text(
                            fiesta.asistire ? '✓ Confirmado' : 'Voy a ir',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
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
                    color: Colors.red.withOpacity(0.3),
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
