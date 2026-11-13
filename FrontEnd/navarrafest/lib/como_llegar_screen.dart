import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:url_launcher/url_launcher.dart';

class ComoLlegarScreen extends StatefulWidget {
  const ComoLlegarScreen({super.key});

  @override
  State<ComoLlegarScreen> createState() => _ComoLlegarScreenState();
}

class _ComoLlegarScreenState extends State<ComoLlegarScreen> {
  final TextEditingController _origenController = TextEditingController();
  final TextEditingController _destinoController = TextEditingController();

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
    super.dispose();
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
    bool esOrigen,
  ) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('El servicio de GPS está desactivado.')),
        );
      }
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Permisos de ubicación denegados.')),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Los permisos de ubicación están denegados permanentemente.',
            ),
          ),
        );
      }
      return;
    }

    Position position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    setState(() {
      controller.text = 'Ubicación Actual';
      if (esOrigen) {
        _origenCoordenadasGps = '${position.latitude}, ${position.longitude}';
      } else {
        _destinoCoordenadasGps = '${position.latitude}, ${position.longitude}';
      }
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Ubicación actual obtenida con éxito!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _mostrarSelectorMunicipios(
    TextEditingController controller,
    bool esOrigen,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Selecciona un municipio',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: _municipios.length,
                    itemBuilder: (context, index) {
                      final municipioNombre =
                          _municipios[index]['nombre_municipio'].toString();
                      return ListTile(
                        title: Text(municipioNombre),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        onTap: () {
                          setState(() {
                            controller.text = municipioNombre;
                            if (esOrigen) {
                              _origenCoordenadasGps = null;
                            } else {
                              _destinoCoordenadasGps = null;
                            }
                          });
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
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

    if (origen.isEmpty ||
        destino.isEmpty ||
        origen == 'Selecciona un municipio o usa GPS (botón)' ||
        destino == 'Selecciona un municipio o usa GPS (botón)') {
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

  Widget _construirCampoUnificado({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required VoidCallback onGpsPressed,
    required VoidCallback onSelectorPressed,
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
        TextField(
          controller: controller,
          readOnly: true, // Evita que se abra el teclado nativo; se selecciona mediante el diálogo o GPS
          onTap: onSelectorPressed,
          style: TextStyle(
            color: controller.text.isEmpty
                ? Colors.grey.shade600
                : Colors.red.shade800,
            fontWeight: controller.text.isEmpty
                ? FontWeight.normal
                : FontWeight.bold,
          ),
          decoration: InputDecoration(
            hintText: 'Selecciona un municipio o usa GPS (botón)',
            hintStyle: TextStyle(
              color: Colors.grey.shade500,
              fontWeight: FontWeight.normal,
            ),
            prefixIcon: Icon(icon, color: Colors.red.shade800, size: 20),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.my_location, color: Colors.red.shade800),
                  tooltip: 'Usar mi ubicación actual',
                  onPressed: onGpsPressed,
                ),
                const Icon(Icons.arrow_drop_down_rounded, color: Colors.grey),
                const SizedBox(width: 8),
              ],
            ),
            filled: true,
            fillColor: Colors.white,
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
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'NavarraFest',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const Text(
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
          ? Center(child: CircularProgressIndicator(color: Colors.red.shade800))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _construirCampoUnificado(
                    label: 'Origen del viaje:',
                    controller: _origenController,
                    icon: Icons.location_on_outlined,
                    onGpsPressed: () =>
                        _obtenerUbicacionGPS(_origenController, true),
                    onSelectorPressed: () =>
                        _mostrarSelectorMunicipios(_origenController, true),
                  ),
                  const SizedBox(height: 24),
                  _construirCampoUnificado(
                    label: 'Destino del viaje:',
                    controller: _destinoController,
                    icon: Icons.flag_outlined,
                    onGpsPressed: () =>
                        _obtenerUbicacionGPS(_destinoController, false),
                    onSelectorPressed: () =>
                        _mostrarSelectorMunicipios(_destinoController, false),
                  ),
                  const SizedBox(height: 32),
                  // BOTÓN FINAL CON ICONO Y TEXTO
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _planificarViajeEnGoogleMaps,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade800,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.map_rounded, color: Colors.white),
                      label: const Text(
                        'Planificar Viaje (Google Maps)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
