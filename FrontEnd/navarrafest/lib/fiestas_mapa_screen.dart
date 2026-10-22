import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'fiesta_card.dart';
import 'fiesta_item.dart';

/// Vista de mapa de Navarra: un marcador por fiesta/municipio.
/// Al pulsar un marcador (o al buscarlo) aparece la misma tarjeta que en la lista.
class FiestasMapaView extends StatefulWidget {
  final List<FiestaItem> fiestas;
  final DateTime dia;
  final VoidCallback onChanged;

  const FiestasMapaView({
    super.key,
    required this.fiestas,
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
  FiestaItem? _seleccionada;

  // Solo dibujamos marcadores de fiestas con coordenadas válidas
  List<FiestaItem> get _conCoordenadas => widget.fiestas
      .where((f) => f.latitud != 0.0 || f.longitud != 0.0)
      .toList();

  // Para buscar sin importar mayúsculas ni tildes ("Baranain" encuentra "Barañain")
  static String _normalizar(String texto) {
    const origen = 'áàäâéèëêíìïîóòöôúùüûñÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑ';
    const destino = 'aaaaeeeeiiiioooouuuunAAAAEEEEIIIIOOOOUUUUN';
    var resultado = texto.toLowerCase();
    for (var i = 0; i < origen.length; i++) {
      resultado = resultado.replaceAll(
        origen[i].toLowerCase(),
        destino[i].toLowerCase(),
      );
    }
    return resultado;
  }

  void _seleccionar(FiestaItem fiesta, {bool centrar = false}) {
    setState(() => _seleccionada = fiesta);
    if (centrar) {
      _mapController.move(LatLng(fiesta.latitud, fiesta.longitud), 12);
    }
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final conCoordenadas = _conCoordenadas;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _centroNavarra,
            initialZoom: 8.5,
            minZoom: 7,
            maxZoom: 17,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, __) {
              FocusScope.of(context).unfocus();
              setState(() => _seleccionada = null);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              // Debe coincidir con tu applicationId (android/app/build.gradle)
              userAgentPackageName: 'com.navarrafest.navarrafest',
            ),
            MarkerLayer(
              markers: conCoordenadas.map((f) {
                final activa = _seleccionada?.idFiesta == f.idFiesta;
                return Marker(
                  point: LatLng(f.latitud, f.longitud),
                  width: 44,
                  height: 44,
                  // La punta del pin queda justo sobre la coordenada
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => _seleccionar(f),
                    child: Icon(
                      Icons.location_on,
                      size: activa ? 44 : 36,
                      color: activa ? Colors.red.shade900 : _rojo,
                    ),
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

        // Buscador de municipios (solo los que tienen fiestas en el día elegido)
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Autocomplete<FiestaItem>(
            displayStringForOption: (f) => f.nombreMunicipio,
            optionsBuilder: (TextEditingValue valor) {
              final consulta = _normalizar(valor.text.trim());
              if (consulta.isEmpty) return const Iterable<FiestaItem>.empty();
              return conCoordenadas.where(
                (f) => _normalizar(f.nombreMunicipio).contains(consulta),
              );
            },
            onSelected: (f) => _seleccionar(f, centrar: true),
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
                        setState(() => _seleccionada = null);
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

        // Tarjeta de la fiesta seleccionada (la misma que en la lista)
        if (_seleccionada != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap:
                  () {}, // evita que un toque en la tarjeta cierre la tarjeta
              child: FiestaCard(
                fiesta: _seleccionada!,
                dia: widget.dia,
                margin: EdgeInsets.zero,
                onChanged: () {
                  widget.onChanged();
                  if (mounted) setState(() {});
                },
              ),
            ),
          ),
      ],
    );
  }
}
