import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:latlong2/latlong.dart';

class MisFiestasScreen extends StatefulWidget {
  const MisFiestasScreen({super.key});

  @override
  State<MisFiestasScreen> createState() => _MisFiestasScreenState();
}

class _MisFiestasScreenState extends State<MisFiestasScreen> {
  List<Map<String, dynamic>> _misFiestasAgrupadas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarMisAsistencias();
  }

  static String _normalizar(String texto) {
    const origen = 'áàäâéèëêíìïîóòöôúùüûñ';
    const destino = 'aaaaeeeeiiiioooouuuun';
    var resultado = texto.toLowerCase().trim();
    for (var i = 0; i < origen.length; i++) {
      resultado = resultado.replaceAll(origen[i], destino[i]);
    }
    return resultado;
  }

  /// Extrae el nombre del municipio desde "Fiestas de Oronz (Oronz/Orontze)"
  static String _extraerNombreMunicipio(String nombreFiesta) {
    final inicio = nombreFiesta.lastIndexOf('(');
    final fin = nombreFiesta.lastIndexOf(')');
    if (inicio != -1 && fin > inicio) {
      return nombreFiesta.substring(inicio + 1, fin).trim();
    }
    return nombreFiesta.replaceFirst(RegExp(r'^Fiestas de\s+', caseSensitive: false), '').trim();
  }

  DateTime? _parseFecha(String f) {
    final p = f.split('/');
    if (p.length != 3) return null;
    final dia = int.tryParse(p[0]);
    final mes = int.tryParse(p[1]);
    final anio = int.tryParse(p[2]);
    if (dia == null || mes == null || anio == null) return null;
    return DateTime(anio, mes, dia);
  }

  Future<void> _cargarMisAsistencias() async {
    final resultados = await Future.wait([
      ApiService.obtenerMisAsistencias(),
      ApiService.obtenerMunicipios(),
    ]);

    final asistencias = resultados[0] as List<dynamic>;
    final municipios = (resultados[1] as List<dynamic>?) ?? [];

    // Indexamos municipios por nombre normalizado para localizar su ID y coordenadas
    final Map<String, Map<String, dynamic>> municipiosPorNombre = {};
    for (final m in municipios) {
      final nombreMuni = m['nombre_municipio']?.toString() ?? '';
      if (nombreMuni.isNotEmpty) {
        municipiosPorNombre[_normalizar(nombreMuni)] = Map<String, dynamic>.from(m);
      }
    }

    // Agrupamos por el nombre de la fiesta
    final Map<String, Map<String, dynamic>> agrupadas = {};
    for (final item in asistencias) {
      final String nombre = item['nombre'] ?? '';
      final String fecha = item['fecha'] ?? '';
      if (nombre.isEmpty) continue;

      if (!agrupadas.containsKey(nombre)) {
        final nombreMuniExtraido = _extraerNombreMunicipio(nombre);
        final infoMuni = municipiosPorNombre[_normalizar(nombreMuniExtraido)];

        agrupadas[nombre] = {
          'nombre': nombre,
          'fechas': <String>[],
          'id_municipio': item['id_municipio'] ?? infoMuni?['id_municipio'],
          'latitud': infoMuni?['latitud'],
          'longitud': infoMuni?['longitud'],
        };
      }

      final List<String> listaFechas = agrupadas[nombre]!['fechas'];
      if (fecha.isNotEmpty && !listaFechas.contains(fecha)) {
        listaFechas.add(fecha);
      }
    }

    final List<Map<String, dynamic>> resultado = agrupadas.values.map((entry) {
      final fechasOrdenadas = List<String>.from(entry['fechas'])
        ..sort((a, b) {
          final fa = _parseFecha(a) ?? DateTime(2100);
          final fb = _parseFecha(b) ?? DateTime(2100);
          return fa.compareTo(fb);
        });
      return {
        ...entry,
        'fechas': fechasOrdenadas,
      };
    }).toList();

    if (mounted) {
      setState(() {
        _misFiestasAgrupadas = resultado;
        _cargando = false;
      });
    }
  }

  void _abrirEnMapa(Map<String, dynamic> fiesta) {
    final List<String> fechas = List<String>.from(fiesta['fechas'] ?? []);
    if (fechas.isEmpty) return;

    // Primer día apuntado (o único día si solo está apuntado a 1)
    final DateTime? fechaInicial = _parseFecha(fechas.first);
    if (fechaInicial == null) return;

    final int? idMunicipio = fiesta['id_municipio'] is int
        ? fiesta['id_municipio']
        : int.tryParse(fiesta['id_municipio']?.toString() ?? '');

    final double? lat = double.tryParse(fiesta['latitud']?.toString() ?? '');
    final double? lon = double.tryParse(fiesta['longitud']?.toString() ?? '');

    // Guardamos en Sesion el estado exacto con el que queremos abrir el mapa
    Sesion.fechaSeleccionada = fechaInicial;
    Sesion.vistaMapa = true;
    Sesion.municipioSeleccionadoId = idMunicipio;
    if (lat != null && lon != null && (lat != 0.0 || lon != 0.0)) {
      Sesion.centroMapa = LatLng(lat, lon);
      Sesion.zoomMapa = 12.0;
    }

    // Navegamos a la pantalla principal (tab Inicio en modo Mapa)
    Navigator.pushNamedAndRemoveUntil(
      context,
      '/festividades',
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        body: Center(
          child: CircularProgressIndicator(color: Colors.red.shade800),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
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
                ' • Mis Fiestas',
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
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // TARJETA DE ESTADÍSTICAS Y FIESTAS
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            color: Colors.red.shade800,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: const Text(
                                'Mis Estadísticas de Fiestas',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.0),
                        child: Divider(height: 1, color: Colors.grey),
                      ),
                      Center(
                        child: _buildStatBox(
                          count: _misFiestasAgrupadas.length.toString(),
                          label: 'Fiestas anotadas',
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Listado de festividades confirmadas:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _misFiestasAgrupadas.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: Text(
                                'Aún no has confirmado asistencia a ninguna fiesta.',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : Column(
                              children: _misFiestasAgrupadas.map((fiesta) {
                                final List<String> fechas = List<String>.from(
                                  fiesta['fechas'] ?? [],
                                );
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.grey.shade200,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 2.0,
                                            ),
                                            child: Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.green.shade600,
                                              size: 20,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              fiesta['nombre'] ?? '',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                height: 1.25,
                                              ),
                                            ),
                                          ),
                                          if (fechas.length > 1) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 4,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: Colors.red.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${fechas.length} días',
                                                maxLines: 1,
                                                softWrap: false,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.red.shade800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (fechas.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            left: 30.0,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  fechas.join('  ·  '),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                onTap: () =>
                                                    _abrirEnMapa(fiesta),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.red.shade800,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: const Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons.map_rounded,
                                                        size: 13,
                                                        color: Colors.white,
                                                      ),
                                                      SizedBox(width: 4),
                                                      Text(
                                                        'Ver en mapa',
                                                        style: TextStyle(
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox({required String count, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
