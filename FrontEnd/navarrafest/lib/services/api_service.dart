import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  // Ahora apuntamos directamente al servidor en internet
  static const String baseUrl = 'https://navafest.onrender.com';

  static Future<void> probarConexion() async {
    try {
      final url = Uri.parse('$baseUrl/test-db');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ ¡Éxito! El backend en la nube dice: $data');
      } else {
        print('❌ Error del servidor: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error conectando. Detalle: $e');
    }
  }
}