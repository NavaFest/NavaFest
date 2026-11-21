import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:navarrafest/services/api_service.dart';

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'fiesta_card.dart';
import 'fiesta_item.dart';
import 'municipio_item.dart';

/// Mapa de Navarra con TODOS los municipios y controles flotantes integrados.
class FiestasMapaView extends StatefulWidget {
  final List<MunicipioItem> municipios;
  final List<FiestaItem> fiestas;
  final List<FiestaItem> todasLasFiestas;
  final DateTime dia;
  final VoidCallback onChanged;
  final VoidCallback? onSeleccionarFecha;
  final ValueChanged<DateTime>? onCambiarFechaDirecta;

  final dynamic miUbicacion;
  final Map<int, RutaInfo> rutasPorMunicipio;

  const FiestasMapaView({
    super.key,
    required this.municipios,
    required this.fiestas,
    required this.todasLasFiestas,
    required this.dia,
    required this.onChanged,
    this.onSeleccionarFecha,
    this.onCambiarFechaDirecta,
    this.miUbicacion,
    this.rutasPorMunicipio = const {},
  });

  @override
  State<FiestasMapaView> createState() => _FiestasMapaViewState();
}

class _FiestasMapaViewState extends State<FiestasMapaView> {
  static const LatLng _centroNavarra = LatLng(42.70, -1.65);
  static const Color _rojo = Color(0xFFC62828);

  final MapController _mapController = MapController();
  int? _seleccionadoId = Sesion.municipioSeleccionadoId;
  List<List<LatLng>> _poligonosNavarra = [];

  @override
  void initState() {
    super.initState();
    _cargarGeoJsonNavarra();
  }

  Future<void> _cargarGeoJsonNavarra() async {
    try {
      final String jsonString = await rootBundle.loadString(
        'assets/geo/navarra.geojson',
      );
      final Map<String, dynamic> data = json.decode(jsonString);

      final List<List<LatLng>> listaPoligonos = [];

      final features = data['features'] as List<dynamic>?;
      if (features != null && features.isNotEmpty) {
        final geometry = features[0]['geometry'] as Map<String, dynamic>;
        final type = geometry['type'] as String;

        if (type == 'MultiPolygon') {
          final multiPolygonCoords = geometry['coordinates'] as List<dynamic>;

          for (final polygonCoords in multiPolygonCoords) {
            final ring = polygonCoords[0] as List<dynamic>;
            final List<LatLng> puntos = ring.map((coord) {
              return LatLng(
                (coord[1] as num).toDouble(),
                (coord[0] as num).toDouble(),
              );
            }).toList();

            listaPoligonos.add(puntos);
          }
        }
      }

      if (mounted) {
        setState(() {
          _poligonosNavarra = listaPoligonos;
        });
      }
    } catch (e) {
      print('❌ Error cargando GeoJSON: $e');
    }
  }

  static String _normalizar(String texto) {
    const origen = 'áàäâéèëêíìïîóòöôúùüûñ';
    const destino = 'aaaaeeeeiiiioooouuuun';
    var resultado = texto.toLowerCase();
    for (var i = 0; i < origen.length; i++) {
      resultado = resultado.replaceAll(origen[i], destino[i]);
    }
    return resultado;
  }

  void _seleccionar(MunicipioItem municipio, {bool centrar = false}) {
    setState(() {
      _seleccionadoId = municipio.idMunicipio;
      Sesion.municipioSeleccionadoId = municipio.idMunicipio; // <--- AÑADIR
    });
    if (centrar) {
      _mapController.move(LatLng(municipio.latitud, municipio.longitud), 12);
      Sesion.centroMapa = LatLng(municipio.latitud, municipio.longitud);
      Sesion.zoomMapa = 12;
    }
    FocusScope.of(context).unfocus();
  }

  void _centrarEnUbicacionActualOInicial() {
    final ubicacion = widget.miUbicacion;
    if (ubicacion != null) {
      const double zoomUbicacion = 8;
      final destino = LatLng(
        (ubicacion.latitude as num).toDouble(),
        (ubicacion.longitude as num).toDouble(),
      );
      _mapController.move(destino, 12);
      Sesion.centroMapa = destino;
      Sesion.zoomMapa = zoomUbicacion;
    } else {
      _mapController.move(_centroNavarra, 8.5);
      Sesion.centroMapa = _centroNavarra;
      Sesion.zoomMapa = 8.5;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fechaFormateada = DateFormat('dd/MM/yyyy').format(widget.dia);

    final conCoordenadas = widget.municipios
        .where((m) => m.latitud != 0.0 || m.longitud != 0.0)
        .toList();

    final delDiaPorId = <int, FiestaItem>{};
    final delDiaPorNombre = <String, FiestaItem>{};
    for (final f in widget.fiestas) {
      delDiaPorId[f.idMunicipio] = f;
      delDiaPorNombre[_normalizar(f.nombreMunicipio)] = f;
    }
    final fiestaPorMunicipio = <int, FiestaItem>{};
    for (final m in conCoordenadas) {
      final f =
          delDiaPorId[m.idMunicipio] ??
          delDiaPorNombre[_normalizar(m.nombreMunicipio)];
      if (f != null) fiestaPorMunicipio[m.idMunicipio] = f;
    }

    bool tieneFiesta(MunicipioItem m) =>
        fiestaPorMunicipio.containsKey(m.idMunicipio);

    int personas(MunicipioItem m) =>
        fiestaPorMunicipio[m.idMunicipio]?.numAsistentes ?? -1;

    final ordenados = [...conCoordenadas]
      ..sort((a, b) => personas(a).compareTo(personas(b)));

    MunicipioItem? seleccionado;
    for (final m in conCoordenadas) {
      if (m.idMunicipio == _seleccionadoId) {
        seleccionado = m;
        break;
      }
    }
    final fiestaSeleccionada = seleccionado == null
        ? null
        : fiestaPorMunicipio[seleccionado.idMunicipio];

    List<FiestaItem> fiestasDeOtrasFechas = const [];
    if (seleccionado != null && fiestaSeleccionada == null) {
      final nombre = _normalizar(seleccionado.nombreMunicipio);
      final id = seleccionado.idMunicipio;
      fiestasDeOtrasFechas = widget.todasLasFiestas
          .where(
            (f) =>
                (f.idMunicipio != 0 && f.idMunicipio == id) ||
                _normalizar(f.nombreMunicipio) == nombre,
          )
          .toList();
    }
    int maxAsistentesDia = 0;
    for (final f in widget.fiestas) {
      if (f.numAsistentes > maxAsistentesDia) {
        maxAsistentesDia = f.numAsistentes;
      }
    }

    return Stack(
      children: [
        // 1. EL MAPA DE FONDO
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: Sesion.centroMapa,
            initialZoom: Sesion.zoomMapa,
            minZoom: 8,
            maxZoom: 17,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onPositionChanged: (camera, hasGesture) {
              Sesion.centroMapa = camera.center!;
              Sesion.zoomMapa = camera.zoom!;
            },
            onTap: (_, _) {
              FocusScope.of(context).unfocus();
              setState(() {
                _seleccionadoId = null;
                Sesion.municipioSeleccionadoId = null;
              });
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.navarrafest',
            ),
            if (_poligonosNavarra.isNotEmpty)
              PolygonLayer(
                polygons: _poligonosNavarra.map((puntos) {
                  return Polygon(
                    points: puntos,
                    borderColor: const Color(0xFFE51400), // Rojo Navarra
                    borderStrokeWidth: 4,
                    color: Colors.red.withOpacity(
                      0.04,
                    ), // Sombra tenue interior
                  );
                }).toList(),
              ),

            // AÑADIDO: LA CAPA DE MARCADORES QUE AHORA INCLUYE TU PUNTO
            MarkerLayer(
              markers: [
                // 1. Marcadores de los pueblos
                ...ordenados.map((m) {
                  final activo = tieneFiesta(m);
                  final elegido = m.idMunicipio == _seleccionadoId;
                  final gente = personas(m);

                  const double tamanoSinFiesta = 18.0;
                  const double tamanoMinFiesta = 24.0;
                  const double tamanoMaxFiesta = 46.0;

                  Color color;
                  double tamano;
                  bool destacarFuerte = false;

                  if (!activo) {
                    color = elegido
                        ? Colors.grey.shade800
                        : Colors.grey.shade500;
                    tamano = tamanoSinFiesta;
                  } else {
                    final asistentesEfectivos = gente > 0 ? gente : 0;
                    final double ratio = maxAsistentesDia > 0
                        ? (asistentesEfectivos / maxAsistentesDia).clamp(
                            0.0,
                            1.0,
                          )
                        : 0.0;

                    tamano =
                        tamanoMinFiesta +
                        ratio * (tamanoMaxFiesta - tamanoMinFiesta);

                    color =
                        Color.lerp(
                          const Color(
                            0xFFE53935,
                          ), // Rojo vivo suave (evita el rosa claro)
                          const Color(
                            0xFF7F0000,
                          ), // Rojo intenso profundo (evita el casi negro)
                          ratio,
                        ) ??
                        _rojo;

                    if (maxAsistentesDia > 0 && ratio >= 0.65) {
                      destacarFuerte = true;
                    }
                  }

                  if (elegido) tamano += 6.0;

                  final caja = tamano + 12.0;

                  return Marker(
                    point: LatLng(m.latitud, m.longitud),
                    width: caja,
                    height: caja,
                    alignment: Alignment.topCenter,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _seleccionar(m),
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          if (destacarFuerte || elegido)
                            Container(
                              width: tamano * 0.72,
                              height: tamano * 0.72,
                              margin: EdgeInsets.only(bottom: tamano * 0.14),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withOpacity(0.35),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          Icon(
                            Icons.location_on_rounded,
                            size: tamano,
                            color: color,
                          ),
                        ],
                      ),
                    ),
                  );
                }),

                // 2. Tu marcador azul (si has pulsado el radar)
                if (widget.miUbicacion != null)
                  Marker(
                    point: LatLng(
                      widget.miUbicacion.latitude,
                      widget.miUbicacion.longitude,
                    ),
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),

            RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),

        // 2. BUSCADOR FLOTANTE SUPERIOR
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Autocomplete<MunicipioItem>(
              displayStringForOption: (m) => m.nombreMunicipio,
              optionsBuilder: (TextEditingValue valor) {
                final consulta = _normalizar(valor.text.trim());
                if (consulta.isEmpty) {
                  return const Iterable<MunicipioItem>.empty();
                }
                return conCoordenadas.where(
                  (m) => _normalizar(m.nombreMunicipio).contains(consulta),
                );
              },
              onSelected: (m) => _seleccionar(m, centrar: true),
              fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: InputDecoration(
                    hintText: 'Buscar municipio...',
                    hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: Colors.red.shade800,
                    ),
                    suffixIcon: controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 20),
                            onPressed: () {
                              controller.clear();
                              focusNode.unfocus();
                              setState(() {
                                _seleccionadoId = null;
                                Sesion.municipioSeleccionadoId = null;
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.transparent,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // 3. TARJETA FLOTANTE DE FECHA
        Positioned(
          top: 65,
          left: 16,
          right: 16,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 10.0,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.08),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Fecha seleccionada',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        fechaFormateada,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade800,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text(
                      'Cambiar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: widget.onSeleccionarFecha,
                  ),
                ],
              ),
            ),
          ),
        ),

        // 4. TARJETA INFERIOR FLOTANTE
        if (seleccionado != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 70,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: fiestaSeleccionada != null
                  ? FiestaCard(
                      fiesta: fiestaSeleccionada,
                      dia: widget.dia,
                      margin: EdgeInsets.zero,
                      miUbicacion: widget.miUbicacion,
                      rutaCarretera: widget
                          .rutasPorMunicipio[fiestaSeleccionada.idMunicipio],
                      onChanged: () {
                        widget.onChanged();
                        if (mounted) setState(() {});
                      },
                    )
                  : _MunicipioSinFiestaCard(
                      nombre: seleccionado.nombreMunicipio,
                      latitud: seleccionado.latitud,
                      longitud: seleccionado.longitud,
                      dia: widget.dia,
                      fiestas: fiestasDeOtrasFechas,
                      onSeleccionarFiesta: widget.onCambiarFechaDirecta,
                    ),
            ),
          ),
        // 5. BOTÓN FLOTANTE ABAJO A LA IZQUIERDA (UBICACIÓN ACTUAL O INICIAL)
        Positioned(
          left: 16,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: 'btn_ubicacion_mapa',
            mini: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.red.shade800,
            elevation: 4,
            onPressed: _centrarEnUbicacionActualOInicial,
            child: Icon(
              widget.miUbicacion != null
                  ? Icons.my_location_rounded
                  : Icons.explore_rounded,
              size: 20,
            ),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta flotante para un municipio sin fiesta el día seleccionado
class _MunicipioSinFiestaCard extends StatelessWidget {
  final String nombre;
  final double latitud;
  final double longitud;
  final DateTime dia;
  final List<FiestaItem> fiestas;
  final ValueChanged<DateTime>? onSeleccionarFiesta;
  const _MunicipioSinFiestaCard({
    required this.nombre,
    required this.latitud,
    required this.longitud,
    required this.dia,
    required this.fiestas,
    this.onSeleccionarFiesta,
  });

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat('dd/MM/yyyy').format(dia);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on_rounded,
                  size: 20,
                  color: Colors.red.shade800,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111111),
                    ),
                  ),
                ),
                // boton coche como llegar
                BotonComoLlegar(latitud: latitud, longitud: longitud),
              ],
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Icon(
                  Icons.event_busy_rounded,
                  size: 16,
                  color: Colors.grey[500],
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Sin fiestas el $fecha',
                    style: TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (fiestas.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  'No hay fiestas registradas en todo el año para este municipio.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else ...[
              Text(
                'Otras fechas de sus fiestas:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 8),
              for (final f in fiestas) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 6.0),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      final fechaInicio = DateTime.tryParse(f.fechaInicio);
                      if (fechaInicio != null && onSeleccionarFiesta != null) {
                        onSeleccionarFiesta!(fechaInicio);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10.0,
                        vertical: 8.0,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_rounded,
                            size: 16,
                            color: Colors.red.shade800,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${f.nombreFiesta}: ${f.rangoFechasFormateado}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.red.shade800,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 13,
                            color: Colors.red.shade800,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
