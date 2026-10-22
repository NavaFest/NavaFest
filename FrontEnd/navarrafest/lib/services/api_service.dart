import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import 'dart:convert';

class Sesion {
  static String? token;
}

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
        final List lista = jsonDecode(utf8.decode(response.bodyBytes));
        print(
          '📋 [CONSULTA DESDE BBDD] (${lista.length} municipios encontrados):',
        );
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

  // INICIAR SESIÓN (POST)
  static Future<bool> login(String usuario, String contrasena) async {
    try {
      // 1. Añadimos el /auth a la ruta
      final url = Uri.parse('$baseUrl/auth/login');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'identificador':
              usuario, // 2. Cambiamos 'nombre_usuario' por 'identificador'
          'contrasena': contrasena,
        }),
      );

      if (response.statusCode == 200) {
        print('✅ Login exitoso');
        // Opcional: Aquí verás el token que te devuelve Python en consola
        print(response.body);
        Sesion.token = jsonDecode(response.body)['access_token'];
        return true;
      } else {
        print('❌ Error de login: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error de conexión: $e');
      return false;
    }
  }

  // OBTENER FIESTAS POR FECHA (GET CON TOKEN)
  static Future<List<dynamic>> obtenerFiestasPorFecha(String fecha) async {
    try {
      final url = Uri.parse('$baseUrl/fiestas/?fecha=$fecha');

      final Map<String, String> headers = {'Content-Type': 'application/json'};

      // Si el usuario ha iniciado sesión, adjuntamos el token Bearer
      if (Sesion.token != null && Sesion.token!.isNotEmpty) {
        headers['Authorization'] = 'Bearer ${Sesion.token}';
      }

      final response = await http.get(url, headers: headers);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('❌ Error al obtener fiestas: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error de conexión al obtener fiestas: $e');
      return [];
    }
  }

  // CONFIRMAR ASISTENCIA (POST)
  static Future<bool> confirmarAsistencia(int idFiesta, DateTime fecha) async {
    try {
      final dia = DateFormat('yyyy-MM-dd').format(fecha);
      final r = await http.post(
        Uri.parse('$baseUrl/fiestas/$idFiesta/asistencia?fecha=$dia'),
        headers: {'Authorization': 'Bearer ${Sesion.token}'},
      );
      // Muestra en la consola de Flutter el código y la respuesta del servidor
      print('STATUS ASISTENCIA: ${r.statusCode}');
      print('BODY ASISTENCIA: ${r.body}');
      return r.statusCode == 200 || r.statusCode == 201;
    } catch (e) {
      print('❌ Error de conexión: $e');
      return false;
    }
  }

  //CANCELAR ASISTENCIA (DELETE)
  static Future<bool> cancelarAsistencia(int idFiesta, DateTime fecha) async {
    try {
      final dia = DateFormat('yyyy-MM-dd').format(fecha);
      final r = await http.delete(
        Uri.parse('$baseUrl/fiestas/$idFiesta/asistencia?fecha=$dia'),
        headers: {'Authorization': 'Bearer ${Sesion.token}'},
      );
      return r.statusCode == 200 || r.statusCode == 204;
    } catch (e) {
      print('❌ Error de conexión: $e');
      return false;
    }
  }

  // CREAR CUENTA (POST)
  static Future<bool> registrarUsuario(
    String usuario,
    String email,
    String contrasena,
    String nombre,
    String apellido1,
    String apellido2,
    String sexo,
    String fechaNacimiento,
  ) async {
    try {
      final url = Uri.parse('$baseUrl/auth/registro');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre_usuario': usuario,
          'email': email,
          'contrasena': contrasena,
          'nombre': nombre,
          'apellido1': apellido1,
          'apellido2': apellido2,
          'sexo': sexo,
          'fecha_nacimiento': fechaNacimiento,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        print('✅ Usuario creado con éxito');
        return true;
      } else {
        print('❌ Error de registro: ${response.statusCode} - ${response.body}');
        return false;
      }
    } catch (e) {
      print('❌ Error de conexión: $e');
      return false;
    }
  }

  // OBTENER MIS ASISTENCIAS (GET /fiestas/mis-asistencias)
  static Future<List<Map<String, String>>> obtenerMisAsistencias() async {
    try {
      final url = Uri.parse('$baseUrl/fiestas/mis-asistencias');
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (Sesion.token != null && Sesion.token!.isNotEmpty)
            'Authorization': 'Bearer ${Sesion.token}',
        },
      );

      if (response.statusCode == 200) {
        final List datos = jsonDecode(utf8.decode(response.bodyBytes));
        return datos.map<Map<String, String>>((item) {
          final municipio = item['municipio']?['nombre_municipio'] ?? '';
          // fecha_asistencia llega como yyyy-MM-dd -> la pasamos a dd/MM/yyyy
          final p = (item['fecha_asistencia'] ?? '').toString().split('-');
          final fecha = p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : '';
          return {
            'nombre': '${item['nombre_fiesta'] ?? 'Fiesta'} ($municipio)',
            'fecha': fecha,
          };
        }).toList();
      } else {
        print('❌ Error obteniendo mis asistencias: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error de conexión en mis asistencias: $e');
      return [];
    }
  }

  // CAMBIAR CONTRASEÑA (PUT /auth/me/contrasena, CON TOKEN)
  // Devuelve null si ha ido bien, o un texto con el error si algo falla
  static Future<String?> cambiarContrasena(String actual, String nueva) async {
    try {
      final url = Uri.parse('$baseUrl/auth/me/contrasena');
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${Sesion.token}', // el token guardado en el login
        },
        body: jsonEncode({
          'contrasena_actual': actual,
          'contrasena_nueva': nueva,
        }),
      );

      if (response.statusCode == 200) {
        return null; // todo bien
      } else if (response.statusCode == 400) {
        return 'La contraseña actual no es correcta';
      } else if (response.statusCode == 401) {
        return 'Tu sesión ha caducado, vuelve a iniciar sesión';
      } else {
        return 'Error al cambiar la contraseña (${response.statusCode})';
      }
    } catch (e) {
      print('❌ Error de conexión al cambiar contraseña: $e');
      return 'Error de conexión';
    }
  }
}
