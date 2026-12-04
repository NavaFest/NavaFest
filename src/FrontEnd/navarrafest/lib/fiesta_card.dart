import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'fiesta_item.dart';

Future<bool> comprobarYAvisarUbicacion(BuildContext context) async {
  bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    if (context.mounted) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Ubicación desactivada'),
          content: const Text(
            'Activa la ubicación de tu dispositivo para poder calcular la ruta y abrir "Cómo llegar".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE51400),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await Geolocator.openLocationSettings();
              },
              child: const Text('Activar'),
            ),
          ],
        ),
      );
    }
    return false;
  }

  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    if (context.mounted) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Permiso de ubicación necesario'),
          content: const Text(
            'Permite el acceso a tu ubicación para calcular el recorrido hasta este municipio.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE51400),
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(ctx);
                await Geolocator.openAppSettings();
              },
              child: const Text('Ir a Ajustes'),
            ),
          ],
        ),
      );
    }
    return false;
  }

  return true;
}

Future<void> abrirRuta(
  BuildContext context,
  double lat,
  double lon, {
  VoidCallback? onUbicacionActiva,
}) async {
  if (!kIsWeb) {
    final tieneUbicacion = await comprobarYAvisarUbicacion(context);
    if (!tieneUbicacion) return;
    onUbicacionActiva?.call();
  }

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

class BotonComoLlegar extends StatelessWidget {
  final double latitud;
  final double longitud;
  final VoidCallback? onUbicacionActiva;

  const BotonComoLlegar({
    super.key,
    required this.latitud,
    required this.longitud,
    this.onUbicacionActiva,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => abrirRuta(
        context,
        latitud,
        longitud,
        onUbicacionActiva: onUbicacionActiva,
      ),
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
  final VoidCallback? onSolicitarUbicacion;

  const FiestaCard({
    super.key,
    required this.fiesta,
    required this.dia,
    required this.onChanged,
    this.margin = const EdgeInsets.only(bottom: 12.0),
    this.mostrarBoton = true,
    this.miUbicacion,
    this.rutaCarretera,
    this.onSolicitarUbicacion,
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
          '${rutaCarretera!.km.toStringAsFixed(1)} km ($tiempoFormateado)';
    } else if (miUbicacion != null && fiesta.latitud != 0.0) {
      double metros = Geolocator.distanceBetween(
        miUbicacion.latitude,
        miUbicacion.longitude,
        fiesta.latitud,
        fiesta.longitud,
      );
      double km = metros / 1000;
      // Formateamos para que muestre solo 1 decimal (ej: "a 15.2 km")
      distanciaTexto = 'a ${km.toStringAsFixed(1)} km';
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
                              fiesta.nombreMunicipio,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (distanciaTexto.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.directions_car_outlined,
                              size: 15,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                distanciaTexto,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                // boton coche como llegar
                if (fiesta.latitud != 0.0)
                  BotonComoLlegar(
                    latitud: fiesta.latitud,
                    longitud: fiesta.longitud,
                    onUbicacionActiva: onSolicitarUbicacion,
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
