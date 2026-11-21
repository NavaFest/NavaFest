import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';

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

  Future<void> _cargarMisAsistencias() async {
    final asistencias = await ApiService.obtenerMisAsistencias();

    // Agrupamos por el nombre de la fiesta (ej. "Fiestas de Ustés (Ustés/Ustaize)")
    final Map<String, List<String>> agrupadas = {};
    for (final item in asistencias) {
      final String nombre = item['nombre'] ?? '';
      final String fecha = item['fecha'] ?? '';
      if (nombre.isEmpty) continue;

      agrupadas.putIfAbsent(nombre, () => []);
      if (fecha.isNotEmpty && !agrupadas[nombre]!.contains(fecha)) {
        agrupadas[nombre]!.add(fecha);
      }
    }

    // Ordenamos las fechas dentro de cada fiesta (dd/MM/yyyy -> DateTime para comparar)
    DateTime parseFecha(String f) {
      final p = f.split('/');
      if (p.length != 3) return DateTime(2100);
      return DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
    }

    final List<Map<String, dynamic>> resultado = agrupadas.entries.map((entry) {
      final fechasOrdenadas = [...entry.value]
        ..sort((a, b) => parseFecha(a).compareTo(parseFecha(b)));
      return {'nombre': entry.key, 'fechas': fechasOrdenadas};
    }).toList();

    if (mounted) {
      setState(() {
        _misFiestasAgrupadas = resultado;
        _cargando = false;
      });
    }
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
                                        const SizedBox(height: 6),
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            left: 30.0,
                                          ),
                                          child: Text(
                                            fechas.join('  ·  '),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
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
