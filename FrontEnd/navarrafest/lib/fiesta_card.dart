import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:navarrafest/services/api_service.dart';

import 'fiesta_item.dart';

/// Tarjeta de una fiesta modernizada con estilo flotante y limpio.
class FiestaCard extends StatelessWidget {
  final FiestaItem fiesta;
  final DateTime dia;
  final VoidCallback onChanged;
  final EdgeInsetsGeometry margin;
  final bool mostrarBoton;

  const FiestaCard({
    super.key,
    required this.fiesta,
    required this.dia,
    required this.onChanged,
    this.margin = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    this.mostrarBoton = true,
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
      // Si la API falla, deshacemos el cambio
      fiesta.asistire = !nuevoEstado;
      fiesta.numAsistentes += nuevoEstado ? -1 : 1;
      onChanged();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo actualizar la asistencia'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // FILA SUPERIOR: Nombre de la fiesta y Municipio con icono estilizado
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
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 16,
                            color: Colors.red.shade800,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            fiesta.nombreMunicipio,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // FECHAS CON ICONO
            Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 15,
                  color: Colors.grey[500],
                ),
                const SizedBox(width: 8),
                Text(
                  fiesta.rangoFechasFormateado,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14.0),
              child: Divider(height: 1, color: Colors.grey.shade100),
            ),

            // FILA INFERIOR: Asistentes y Botón moderno
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.people_alt_rounded,
                      size: 18,
                      color: Colors.grey[500],
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${NumberFormat.decimalPattern('es').format(fiesta.numAsistentes)} acuden',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
                if (mostrarBoton)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: fiesta.asistire
                          ? Colors.green.shade600
                          : Colors.red.shade800,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: Icon(
                      fiesta.asistire
                          ? Icons.check_rounded
                          : Icons.add_task_rounded,
                      size: 16,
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
