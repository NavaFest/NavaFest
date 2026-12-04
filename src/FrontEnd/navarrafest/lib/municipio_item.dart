// Modelo de un municipio (para el mapa general)
class MunicipioItem {
  final int idMunicipio;
  final String nombreMunicipio;
  final double latitud;
  final double longitud;

  const MunicipioItem({
    required this.idMunicipio,
    required this.nombreMunicipio,
    required this.latitud,
    required this.longitud,
  });

  // Mapea el JSON de GET /municipios/
  factory MunicipioItem.fromJson(Map<String, dynamic> json) {
    double parseDoubleSeguro(dynamic valor) {
      if (valor == null) return 0.0;
      if (valor is num) return valor.toDouble();
      if (valor is String) return double.tryParse(valor) ?? 0.0;
      return 0.0;
    }

    return MunicipioItem(
      idMunicipio: json['id_municipio'] ?? 0,
      nombreMunicipio: json['nombre_municipio'] ?? 'Municipio',
      latitud: parseDoubleSeguro(json['latitud']),
      longitud: parseDoubleSeguro(json['longitud']),
    );
  }
}