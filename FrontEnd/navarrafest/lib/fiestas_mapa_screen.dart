import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import 'fiesta_card.dart';
import 'fiesta_item.dart';
import 'municipio_item.dart';

/// Mapa de Navarra con TODOS los municipios.
/// - Rojo: tienen fiesta en el día seleccionado (tarjeta con botón "Voy a ir").
/// - Gris: no tienen fiesta ese día (tarjeta sencilla, sin botón).
class FiestasMapaView extends StatefulWidget {
  /// Todos los municipios (GET /municipios/).
  final List<MunicipioItem> municipios;

  /// Fiestas que se celebran el día seleccionado (con asistentes de ese día).
  final List<FiestaItem> fiestas;

  /// Todas las fiestas, de cualquier fecha (solo para mostrar sus fechas en
  /// los municipios que no tienen fiesta el día seleccionado).
  final List<FiestaItem> todasLasFiestas;

  /// Día seleccionado en la pantalla principal.
  final DateTime dia;

  final VoidCallback onChanged;

  const FiestasMapaView({
    super.key,
    required this.municipios,
    required this.fiestas,
    required this.todasLasFiestas,
    required this.dia,
    required this.onChanged,
  });

  @override
  State<FiestasMapaView> createState() => _FiestasMapaViewState();
}

class _FiestasMapaViewState extends State<FiestasMapaView> {
  static const LatLng _centroNavarra = LatLng(42.70, -1.65);
  static const Color _rojo = Color(0xFFE51400);

  final MapController _mapController = MapController();

  // Guardamos el id del municipio (no la fiesta): así, al cambiar de fecha,
  // la tarjeta se actualiza sola (pasa de fiesta a "sin fiestas" o al revés).
  int? _seleccionadoId;

  // Para buscar sin importar mayúsculas ni tildes ("Baranain" encuentra "Barañain")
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
    setState(() => _seleccionadoId = municipio.idMunicipio);
    if (centrar) {
      _mapController.move(
        LatLng(municipio.latitud, municipio.longitud),
        12,
      );
    }
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    // Solo municipios con coordenadas válidas
    final conCoordenadas = widget.municipios
        .where((m) => m.latitud != 0.0 || m.longitud != 0.0)
        .toList();

    // Fiesta del día de cada municipio (idMunicipio -> fiesta). Se cruza por id
    // y, si el id no coincide, por nombre del municipio (sin tildes/mayúsculas).
    final delDiaPorId = <int, FiestaItem>{};
    final delDiaPorNombre = <String, FiestaItem>{};
    for (final f in widget.fiestas) {
      delDiaPorId[f.idMunicipio] = f;
      delDiaPorNombre[_normalizar(f.nombreMunicipio)] = f;
    }
    final fiestaPorMunicipio = <int, FiestaItem>{};
    for (final m in conCoordenadas) {
      final f = delDiaPorId[m.idMunicipio] ??
          delDiaPorNombre[_normalizar(m.nombreMunicipio)];
      if (f != null) fiestaPorMunicipio[m.idMunicipio] = f;
    }

    bool tieneFiesta(MunicipioItem m) =>
        fiestaPorMunicipio.containsKey(m.idMunicipio);

    // Primero los grises y al final los rojos, para que los rojos queden encima
    final ordenados = [...conCoordenadas]
      ..sort((a, b) {
        final pa = tieneFiesta(a) ? 1 : 0;
        final pb = tieneFiesta(b) ? 1 : 0;
        return pa.compareTo(pb);
      });

    MunicipioItem? seleccionado;
    for (final m in conCoordenadas) {
      if (m.idMunicipio == _seleccionadoId) {
        seleccionado = m;
        break;
      }
    }
    final fiestaSeleccionada =
        seleccionado == null ? null : fiestaPorMunicipio[seleccionado.idMunicipio];

    // Municipio gris: buscamos sus fiestas en otras fechas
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

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _centroNavarra,
            initialZoom: 8.5,
            minZoom: 7,
            maxZoom: 17,
            // Todos los gestos menos la rotación (el norte siempre arriba)
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, __) {
              FocusScope.of(context).unfocus();
              setState(() => _seleccionadoId = null);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              // Debe coincidir con tu applicationId (android/app/build.gradle)
              userAgentPackageName: 'com.example.navarrafest',
            ),
            MarkerLayer(
              markers: ordenados.map((m) {
                final activo = tieneFiesta(m);
                final elegido = m.idMunicipio == _seleccionadoId;
                final color = activo
                    ? (elegido ? Colors.red.shade900 : _rojo)
                    : (elegido ? Colors.grey.shade800 : Colors.grey.shade500);
                final tamano = elegido ? 44.0 : (activo ? 36.0 : 26.0);
                return Marker(
                  point: LatLng(m.latitud, m.longitud),
                  width: 44,
                  height: 44,
                  // La punta del pin queda justo sobre la coordenada
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => _seleccionar(m),
                    child: Icon(Icons.location_on, size: tamano, color: color),
                  ),
                );
              }).toList(),
            ),
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),

        // Buscador: todos los municipios de Navarra
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Autocomplete<MunicipioItem>(
            displayStringForOption: (m) => m.nombreMunicipio,
            optionsBuilder: (TextEditingValue valor) {
              final consulta = _normalizar(valor.text.trim());
              if (consulta.isEmpty) return const Iterable<MunicipioItem>.empty();
              return conCoordenadas.where(
                (m) => _normalizar(m.nombreMunicipio).contains(consulta),
              );
            },
            onSelected: (m) => _seleccionar(m, centrar: true),
            fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
              return Material(
                elevation: 3,
                borderRadius: BorderRadius.circular(10),
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  decoration: InputDecoration(
                    hintText: 'Buscar municipio',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        controller.clear();
                        focusNode.unfocus();
                        setState(() => _seleccionadoId = null);
                      },
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Tarjeta del municipio seleccionado
        if (seleccionado != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {}, // evita que un toque en la tarjeta la cierre
              child: fiestaSeleccionada != null
                  ? FiestaCard(
                      fiesta: fiestaSeleccionada,
                      dia: widget.dia,
                      margin: EdgeInsets.zero,
                      onChanged: () {
                        widget.onChanged();
                        if (mounted) setState(() {});
                      },
                    )
                  : _MunicipioSinFiestaCard(
                      nombre: seleccionado.nombreMunicipio,
                      dia: widget.dia,
                      fiestas: fiestasDeOtrasFechas,
                    ),
            ),
          ),
      ],
    );
  }
}

/// Tarjeta sencilla para un municipio sin fiesta el día seleccionado.
/// Si tiene fiestas en otras fechas, las indica debajo.
class _MunicipioSinFiestaCard extends StatelessWidget {
  final String nombre;
  final DateTime dia;
  final List<FiestaItem> fiestas;

  const _MunicipioSinFiestaCard({
    required this.nombre,
    required this.dia,
    required this.fiestas,
  });

  @override
  Widget build(BuildContext context) {
    final fecha = DateFormat('dd/MM/yyyy').format(dia);
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(Icons.location_on, size: 18, color: Colors.grey.shade600),
                const SizedBox(width: 6),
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
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.event_busy, size: 16, color: Colors.grey),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    fiestas.isEmpty
                        ? 'Sin fiestas registradas'
                        : 'Sin fiestas el $fecha',
                    style: TextStyle(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            // Sus fiestas en otras fechas
            for (final f in fiestas) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.event, size: 16, color: Color(0xFFE51400)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${f.nombreFiesta}: ${f.rangoFechasFormateado}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}