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
    return MunicipioItem(
      idMunicipio: json['id_municipio'] ?? 0,
      nombreMunicipio: json['nombre_municipio'] ?? 'Municipio',
      latitud: (json['latitud'] as num?)?.toDouble() ?? 0.0,
      longitud: (json['longitud'] as num?)?.toDouble() ?? 0.0,
    );
  }
}