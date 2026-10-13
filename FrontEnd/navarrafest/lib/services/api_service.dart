import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  static const String baseUrl = 'https://navafest.onrender.com';

  // INSERTAR (POST)
  static Future<void> insertarMunicipioPrueba(String nombre) async {
    try {
      final url = Uri.parse('$baseUrl/test/municipio');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'nombre_municipio': nombre}),
      );

      if (response.statusCode == 200) {
        print('✅ [INSERTADO EN BBDD]: ${response.body}');
      } else {
        print('❌ Error insertando: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('❌ Error de conexión: $e');
    }
  }

  // CONSULTAR (GET)
  static Future<void> consultarMunicipiosPrueba() async {
    try {
      final url = Uri.parse('$baseUrl/test/municipios');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List lista = jsonDecode(response.body);
        print('📋 [CONSULTA DESDE BBDD] (${lista.length} municipios encontrados):');
        for (var m in lista) {
          print('  - ID: ${m['id']} | Nombre: ${m['nombre']}');
        }
      } else {
        print('❌ Error consultando: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error de conexión: $e');
    }
  }
}