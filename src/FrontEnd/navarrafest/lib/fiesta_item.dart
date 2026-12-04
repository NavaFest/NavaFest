// Modelo de datos para las Fiestas (compartido por la lista y el mapa)
class FiestaItem {
  final int idFiesta;
  final int idMunicipio;  
  final String nombreFiesta;
  final String nombreMunicipio;
  final String fechaInicio;
  final String fechaFin;
  final double latitud;
  final double longitud;
  int numAsistentes;
  bool asistire;

  FiestaItem({
    required this.idFiesta,
    required this.idMunicipio,
    required this.nombreFiesta,
    required this.nombreMunicipio,
    required this.fechaInicio,
    required this.fechaFin,
    required this.latitud,
    required this.longitud,
    this.numAsistentes = 0,
    this.asistire = false,
  });

  // Mapea el JSON devuelto por tu Back-End
  factory FiestaItem.fromJson(Map<String, dynamic> json) {
    final municipio = json['municipio'] ?? {};
    
    double parseDoubleSeguro(dynamic valor) {
      if (valor == null) return 0.0;
      if (valor is num) return valor.toDouble();
      if (valor is String) return double.tryParse(valor) ?? 0.0;
      return 0.0;
    }

    return FiestaItem(
      idFiesta: json['id_fiesta'] ?? 0,
      idMunicipio: json['id_municipio'] ?? municipio['id_municipio'] ?? 0,
      nombreFiesta: json['nombre_fiesta'] ?? 'Fiesta',
      nombreMunicipio: municipio['nombre_municipio'] ?? 'Municipio',
      fechaInicio: json['fecha_inicio'] ?? '',
      fechaFin: json['fecha_fin'] ?? '',
      latitud: parseDoubleSeguro(municipio['latitud']),
      longitud: parseDoubleSeguro(municipio['longitud']),
      numAsistentes: json['num_asistentes'] ?? 0,
      asistire: json['asistire'] ?? false,
    );
  }

  // Método helper para formatear fechas individuales o rangos
  static String _formatearFecha(String fechaStr) {
    if (fechaStr.isEmpty) return '';
    try {
      DateTime d = DateTime.parse(fechaStr);
      String dia = d.day.toString().padLeft(2, '0');
      String mes = d.month.toString().padLeft(2, '0');
      return '$dia/$mes/${d.year}';
    } catch (_) {
      return fechaStr;
    }
  }

  // Getter para obtener el rango formateado: "16/06/2027 - 20/06/2027"
  String get rangoFechasFormateado {
    if (fechaInicio.isEmpty || fechaFin.isEmpty) return '';

    String inicio = _formatearFecha(fechaInicio);
    String fin = _formatearFecha(fechaFin);

    if (inicio == fin) {
      return inicio; // Si la fiesta dura un solo día
    }
    return '$inicio - $fin';
  }
}