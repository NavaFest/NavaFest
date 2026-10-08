import 'package:http/http.dart' as http;
import 'dart:convert';

class ApiService {
  // ATENCIÓN AL EMULADOR: 
  // Si pruebas la app en tu navegador web o como app de Windows usa 'http://127.0.0.1:8000'
  // Si pruebas la app en un emulador de ANDROID, cambia esto por 'http://10.0.2.2:8000'
  static const String baseUrl = 'http://localhost:8000';

  // Esta función llama a la ruta que creamos ayer en FastAPI
  static Future<void> probarConexion() async {
    try {
      final url = Uri.parse('$baseUrl/test-db');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('✅ ¡Éxito! El backend dice: $data');
      } else {
        print('❌ Error del servidor: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error conectando: Asegúrate de que Uvicorn está encendido. Detalle: $e');
    }
  }
}