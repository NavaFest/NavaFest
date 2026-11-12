import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import 'fiesta_item.dart';

//google maps link personalizado
Future<void> abrirRuta(BuildContext context, double lat, double lon) async {
  final url = Uri.parse(
    'https://www.google.com/maps/dir/?api=1'
    '&destination=$lat,$lon'
    '&travelmode=driving',
  );

  bool ok = false;
  try {
    ok = await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (e) {
    ok = false;
  }

  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir Google Maps')),
    );
  }
}

//boton coche con el texto "Cómo llegar" debajo
class BotonComoLlegar extends StatelessWidget {
  final double latitud;
  final double longitud;

  const BotonComoLlegar({
    super.key,
    required this.latitud,
    required this.longitud,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => abrirRuta(context, latitud, longitud),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.directions_car, color: Color(0xFFE51400)),
            SizedBox(height: 2),
            Text(
              'Cómo llegar',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFFE51400),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta de una fiesta. La usan tanto la vista de lista como la de mapa.
class FiestaCard extends StatelessWidget {
  final FiestaItem fiesta;
  final DateTime dia;
  final VoidCallback onChanged;
  final EdgeInsetsGeometry margin;
  final bool mostrarBoton;

  // AÑADIDO: Recibimos la ubicación del usuario y la ruta por carretera (si ya cargó)
  final dynamic miUbicacion;
  final RutaInfo? rutaCarretera;

  const FiestaCard({
    super.key,
    required this.fiesta,
    required this.dia,
    required this.onChanged,
    this.margin = const EdgeInsets.only(bottom: 12.0),
    this.mostrarBoton = true,
    this.miUbicacion,
    this.rutaCarretera,
  });

  Future<void> _alternarAsistencia(BuildContext context) async {
    final nuevoEstado = !fiesta.asistire;

    // Cambio optimista en la interfaz
    fiesta.asistire = nuevoEstado;
    fiesta.numAsistentes += nuevoEstado ? 1 : -1;
    onChanged();

    final ok = nuevoEstado
        ? await ApiService.confirmarAsistencia(fiesta.idFiesta, dia)
        : await ApiService.cancelarAsistencia(fiesta.idFiesta, dia);

    if (!ok) {
      fiesta.asistire = !nuevoEstado;
      fiesta.numAsistentes += nuevoEstado ? -1 : 1;
      onChanged();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo actualizar la asistencia')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. CÁLCULO DE DISTANCIA (MVP 3)
    String distanciaTexto = '';
    if (rutaCarretera != null) {
      final int mins = rutaCarretera!.minutos;
      final String tiempoFormateado = mins >= 60
          ? '${mins ~/ 60} h ${mins % 60} min'
          : '$mins min';
      distanciaTexto =
          '  •  ${rutaCarretera!.km.toStringAsFixed(1)} km ($tiempoFormateado)';
    } else if (miUbicacion != null && fiesta.latitud != 0.0) {
      double metros = Geolocator.distanceBetween(
        miUbicacion.latitude,
        miUbicacion.longitude,
        fiesta.latitud,
        fiesta.longitud,
      );
      double km = metros / 1000;
      // Formateamos para que muestre solo 1 decimal (ej: "a 15.2 km")
      distanciaTexto = '  •  a ${km.toStringAsFixed(1)} km';
    }

    return Card(
      elevation: 2,
      margin: margin,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FILA SUPERIOR
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fiesta.nombreFiesta,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111111),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color: Color(0xFFE51400),
                          ),
                          const SizedBox(width: 4),
                          // 2. AÑADIMOS EL TEXTO DE LOS KILÓMETROS
                          Expanded(
                            child: Text(
                              '${fiesta.nombreMunicipio}$distanciaTexto',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // boton coche como llegar
                if (fiesta.latitud != 0.0)
                  BotonComoLlegar(
                    latitud: fiesta.latitud,
                    longitud: fiesta.longitud,
                  ),
              ],
            ),
            const SizedBox(height: 10),

            // FECHAS
            Row(
              children: [
                const Icon(Icons.event, size: 16, color: Colors.grey),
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

            // BOTÓN VOY A IR
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.people_alt, size: 18, color: Colors.grey),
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
                    fiesta.asistire ? Icons.check : Icons.add_task,
                    size: 18,
                  ),
                  label: Text(
                    fiesta.asistire ? 'Confirmado' : 'Voy a ir',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  onPressed: () => _alternarAsistencia(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
