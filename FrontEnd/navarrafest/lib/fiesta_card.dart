import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:navarrafest/services/api_service.dart';

import 'fiesta_item.dart';

/// Tarjeta de una fiesta. La usan tanto la vista de lista como la de mapa,
/// así el botón "Voy a ir" se comporta igual en las dos.
class FiestaCard extends StatelessWidget {
  final FiestaItem fiesta;

  /// Día seleccionado en la pantalla principal (se envía a la API al confirmar).
  final DateTime dia;

  /// Se llama cada vez que cambia el estado de la fiesta (para que la pantalla
  /// padre se redibuje).
  final VoidCallback onChanged;

  final EdgeInsetsGeometry margin;
  final bool mostrarBoton;

  const FiestaCard({
    super.key,
    required this.fiesta,
    required this.dia,
    required this.onChanged,
    this.margin = const EdgeInsets.only(bottom: 12.0),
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
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
            // FILA SUPERIOR: Nombre de la fiesta y Municipio
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nombre de la fiesta (ej. San Fermines)
                      Text(
                        fiesta.nombreFiesta,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF111111),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Municipio con icono (ej. Pamplona)
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color: Color(0xFFE51400),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            fiesta.nombreMunicipio,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // FECHAS CON EL AÑO (ej. 06/07/2027 - 14/07/2027)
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

            // FILA INFERIOR: Asistentes y Botón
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