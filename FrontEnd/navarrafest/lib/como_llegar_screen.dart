import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fiesta_card.dart';

class ComoLlegarScreen extends StatefulWidget {
  const ComoLlegarScreen({super.key});

  @override
  State<ComoLlegarScreen> createState() => _ComoLlegarScreenState();
}

class _ComoLlegarScreenState extends State<ComoLlegarScreen> {
  final TextEditingController _origenController = TextEditingController();
  final TextEditingController _destinoController = TextEditingController();
  final FocusNode _origenFocusNode = FocusNode();
  final FocusNode _destinoFocusNode = FocusNode();

  String? _origenCoordenadasGps;
  String? _destinoCoordenadasGps;

  List<dynamic> _municipios = [];
  bool _cargandoMunicipios = true;

  @override
  void initState() {
    super.initState();
    _cargarMunicipios();
  }

  @override
  void dispose() {
    _origenController.dispose();
    _destinoController.dispose();
    _origenFocusNode.dispose();
    _destinoFocusNode.dispose();
    super.dispose();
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

  Future<void> _cargarMunicipios() async {
    final lista = await ApiService.obtenerMunicipios() ?? [];
    lista.sort(
      (a, b) => a['nombre_municipio'].toString().compareTo(
        b['nombre_municipio'].toString(),
      ),
    );
    if (!mounted) return;
    setState(() {
      _municipios = lista;
      _cargandoMunicipios = false;
    });
  }

  Future<void> _obtenerUbicacionGPS(
    TextEditingController controller,
    FocusNode focusNode,
    bool esOrigen,
  ) async {
    // 1. Si el GPS está apagado o sin permiso, salta exactamente el mismo diálogo
    final tieneUbicacion = await comprobarYAvisarUbicacion(context);
    if (!tieneUbicacion) return;

    // 2. Si está activo, obtenemos las coordenadas como ya hacías
    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    if (!mounted) return;
    focusNode.unfocus();
    setState(() {
      controller.text = 'Ubicación Actual';
      if (esOrigen) {
        _origenCoordenadasGps = '${position.latitude}, ${position.longitude}';
      } else {
        _destinoCoordenadasGps = '${position.latitude}, ${position.longitude}';
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('¡Ubicación actual obtenida con éxito!'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _planificarViajeEnGoogleMaps() async {
    final origen =
        (_origenController.text == 'Ubicación Actual' &&
            _origenCoordenadasGps != null)
        ? _origenCoordenadasGps!
        : _origenController.text.trim();

    final destino =
        (_destinoController.text == 'Ubicación Actual' &&
            _destinoCoordenadasGps != null)
        ? _destinoCoordenadasGps!
        : _destinoController.text.trim();

    if (origen.isEmpty || destino.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, indica un origen y un destino válidos.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&origin=${Uri.encodeComponent(origen)}&destination=${Uri.encodeComponent(destino)}&travelmode=driving',
    );

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo abrir Google Maps.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al abrir el mapa: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _construirBuscadorMunicipio({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required IconData icon,
    required bool esOrigen,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            return RawAutocomplete<String>(
              textEditingController: controller,
              focusNode: focusNode,
              optionsBuilder: (TextEditingValue valor) {
                final consulta = _normalizar(valor.text.trim());
                if (consulta.isEmpty || consulta == 'ubicacion actual') {
                  return const Iterable<String>.empty();
                }
                return _municipios
                    .map((m) => m['nombre_municipio'].toString())
                    .where((nombre) => _normalizar(nombre).contains(consulta));
              },
              onSelected: (String seleccionado) {
                setState(() {
                  controller.text = seleccionado;
                  if (esOrigen) {
                    _origenCoordenadasGps = null;
                  } else {
                    _destinoCoordenadasGps = null;
                  }
                });
                focusNode.unfocus();
              },
              fieldViewBuilder:
                  (
                    context,
                    textEditingController,
                    fieldFocusNode,
                    onFieldSubmitted,
                  ) {
                    return ValueListenableBuilder<TextEditingValue>(
                      valueListenable: textEditingController,
                      builder: (context, value, _) {
                        final tieneTexto = value.text.isNotEmpty;
                        return TextField(
                          controller: textEditingController,
                          focusNode: fieldFocusNode,
                          onChanged: (_) {
                            // Si edita a mano tras haber pulsado GPS, limpiamos las coordenadas
                            if (esOrigen && _origenCoordenadasGps != null) {
                              _origenCoordenadasGps = null;
                            } else if (!esOrigen &&
                                _destinoCoordenadasGps != null) {
                              _destinoCoordenadasGps = null;
                            }
                          },
                          style: TextStyle(
                            color: tieneTexto
                                ? Colors.red.shade800
                                : Colors.grey.shade600,
                            fontWeight: tieneTexto
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Buscar municipio o usar GPS...',
                            hintStyle: TextStyle(
                              color: Colors.grey.shade500,
                              fontWeight: FontWeight.normal,
                              fontSize: 14,
                            ),
                            prefixIcon: Icon(
                              icon,
                              color: Colors.red.shade800,
                              size: 20,
                            ),
                            suffixIcon: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (tieneTexto)
                                  IconButton(
                                    icon: const Icon(
                                      Icons.clear_rounded,
                                      size: 20,
                                      color: Colors.grey,
                                    ),
                                    tooltip: 'Limpiar',
                                    onPressed: () {
                                      textEditingController.clear();
                                      setState(() {
                                        if (esOrigen) {
                                          _origenCoordenadasGps = null;
                                        } else {
                                          _destinoCoordenadasGps = null;
                                        }
                                      });
                                    },
                                  ),
                                IconButton(
                                  icon: Icon(
                                    Icons.my_location,
                                    color: Colors.red.shade800,
                                  ),
                                  tooltip: 'Usar mi ubicación actual',
                                  onPressed: () => _obtenerUbicacionGPS(
                                    controller,
                                    focusNode,
                                    esOrigen,
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.red.shade800,
                                width: 1.5,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 6,
                    borderRadius: BorderRadius.circular(14),
                    color: Colors.white,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: 220,
                        maxWidth: constraints.maxWidth,
                      ),
                      child: ListView.separated(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: options.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: Colors.grey.shade200),
                        itemBuilder: (context, index) {
                          final opcion = options.elementAt(index);
                          return ListTile(
                            dense: true,
                            title: Text(
                              opcion,
                              style: const TextStyle(fontSize: 15),
                            ),
                            onTap: () => onSelected(opcion),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'NavarraFest',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                ' • Cómo llegar',
                style: TextStyle(
                  fontWeight: FontWeight.w300,
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade800,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        body: _cargandoMunicipios
            ? Center(
                child: CircularProgressIndicator(color: Colors.red.shade800),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _construirBuscadorMunicipio(
                      label: 'Origen del viaje:',
                      controller: _origenController,
                      focusNode: _origenFocusNode,
                      icon: Icons.search_rounded,
                      esOrigen: true,
                    ),
                    const SizedBox(height: 24),
                    _construirBuscadorMunicipio(
                      label: 'Destino del viaje:',
                      controller: _destinoController,
                      focusNode: _destinoFocusNode,
                      icon: Icons.search_rounded,
                      esOrigen: false,
                    ),
                    const SizedBox(height: 32),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: ElevatedButton.icon(
                        onPressed: _planificarViajeEnGoogleMaps,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade800,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(
                          Icons.map_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        label: const Flexible(
                          child: Text(
                            'Planificar Viaje (Maps)',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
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
    );
  }
}
