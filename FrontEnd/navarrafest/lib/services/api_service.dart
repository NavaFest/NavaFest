import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:latlong2/latlong.dart';

import '../login_screen.dart';

import '../main.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class Sesion {
  static String? token;
  static String? rol;
  static final ValueNotifier<String?> avatarNotifier = ValueNotifier<String?>(
    null,
  );
  static bool avisoUbicacionOmitido = false;
  static DateTime fechaSeleccionada = DateTime(2027, 1, 1);
  static bool vistaMapa = false;

  static LatLng centroMapa = const LatLng(42.70, -1.65);
  static double zoomMapa = 8.5;
  static int? municipioSeleccionadoId;
}

class RutaInfo {
  final double km;
  final int minutos;

  RutaInfo({required this.km, required this.minutos});
}

class ApiService {
  static const String baseUrl = 'https://navafest.onrender.com';
  static final supabase = Supabase.instance.client;

  static String _claveLogin(String usuario) =>
      'login_${usuario.trim().toLowerCase()}';

  static String _claveVerificacion(String email) =>
      'verif_${email.trim().toLowerCase()}';

  // INICIAR SESIÓN (POST)
  static Future<String?> login(String usuario, String contrasena) async {
    final prefs = await SharedPreferences.getInstance();
    final String clave = _claveLogin(usuario);
    final int ahoraMs = DateTime.now().millisecondsSinceEpoch;
    final int bloqueadoHastaMs = prefs.getInt('${clave}_bloqueado_hasta') ?? 0;

    // 1. Comprobar bloqueo local antes siquiera de llamar al servidor
    if (bloqueadoHastaMs > ahoraMs) {
      final int mins = ((bloqueadoHastaMs - ahoraMs) / 60000).ceil();
      return 'Demasiados intentos fallidos. Inténtalo de nuevo en $mins min.';
    }

    // Si el bloqueo anterior ya expiró, reiniciamos el contador local
    if (bloqueadoHastaMs > 0 && bloqueadoHastaMs <= ahoraMs) {
      await prefs.remove('${clave}_bloqueado_hasta');
      await prefs.setInt('${clave}_intentos_fallidos', 0);
    }

    try {
      final url = Uri.parse('$baseUrl/auth/login');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'identificador': usuario, 'contrasena': contrasena}),
      );

      if (response.statusCode == 200) {
        // Login correcto: limpiamos cualquier intento fallido previo
        await prefs.remove('${clave}_bloqueado_hasta');
        await prefs.setInt('${clave}_intentos_fallidos', 0);

        final token = jsonDecode(response.body)['access_token'];
        Sesion.token = token;
        await prefs.setString('token', token);

        final perfil = await obtenerMiPerfil();
        Sesion.rol = perfil?['rol'];
        Sesion.avatarNotifier.value = perfil?['avatar_url'];
        if (Sesion.rol != null) await prefs.setString('rol', Sesion.rol!);

        return null;
      } else if (response.statusCode == 401 || response.statusCode == 429) {
        String? mensajeServidor;
        try {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          mensajeServidor = data['detail']?.toString();
        } catch (_) {}

        final int intentos =
            (prefs.getInt('${clave}_intentos_fallidos') ?? 0) + 1;

        if (response.statusCode == 429 || intentos >= 5) {
          final int finBloqueo =
              DateTime.now().millisecondsSinceEpoch + (10 * 60 * 1000);
          await prefs.setInt('${clave}_bloqueado_hasta', finBloqueo);
          await prefs.setInt('${clave}_intentos_fallidos', 5);
          return 'Has superado el límite de 5 intentos. Bloqueado durante 10 minutos.';
        }

        await prefs.setInt('${clave}_intentos_fallidos', intentos);
        final int restantes = 5 - intentos;
        return mensajeServidor ?? 
            'Usuario o contraseña incorrectos. Te quedan $restantes intentos.';
      } else {
        return 'Error del servidor (${response.statusCode})';
      }
    } catch (e) {
      return 'Error de conexión con el servidor';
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
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return [];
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
      if (r.statusCode == 401) {
        await manejarSesionCaducada();
        return false;
      }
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
      if (r.statusCode == 401) {
        await manejarSesionCaducada();
        return false;
      }
      return r.statusCode == 200 || r.statusCode == 204;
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
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return [];
      } else {
        print('❌ Error obteniendo mis asistencias: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('❌ Error de conexión en mis asistencias: $e');
      return [];
    }
  }

  static Future<String?> cambiarContrasena(String actual, String nueva) async {
    try {
      final url = Uri.parse('$baseUrl/auth/me/contrasena');
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${Sesion.token}',
        },
        body: jsonEncode({
          'contrasena_actual': actual,
          'contrasena_nueva': nueva,
        }),
      );

      if (response.statusCode == 200) {
        return null;
      } else if (response.statusCode == 400) {
        try {
          final data = jsonDecode(utf8.decode(response.bodyBytes));
          if (data['detail'] != null) {
            return data['detail'].toString();
          }
        } catch (_) {}
        return 'La contraseña actual no es correcta';
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return null;
      } else {
        return 'Error al cambiar la contraseña (${response.statusCode})';
      }
    } catch (e) {
      print('❌ Error de conexión al cambiar contraseña: $e');
      return 'Error de conexión';
    }
  }

  // --- 3. ACTUALIZAR PERFIL ---
  static Future<bool> editarPerfil(Map<String, dynamic> datosNuevos) async {
    try {
      if (Sesion.token == null) return false;

      final url = Uri.parse('$baseUrl/auth/me');
      final response = await http.put(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${Sesion.token}',
        },
        body: jsonEncode(datosNuevos),
      );
      if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return false;
      }
      return response.statusCode == 200;
    } catch (e) {
      print('Error al editar perfil: $e');
      return false;
    }
  }

  // --- 4. CERRAR SESIÓN ---
  static Future<void> cerrarSesion() async {
    Sesion.token = null;
    Sesion.rol = null;
    Sesion.avatarNotifier.value = null;
    Sesion.avisoUbicacionOmitido = false;
    Sesion.fechaSeleccionada = DateTime(2027, 1, 1);
    Sesion.vistaMapa = false;
    Sesion.centroMapa = const LatLng(42.70, -1.65);
    Sesion.zoomMapa = 8.5;
    Sesion.municipioSeleccionadoId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('rol');
  }

  // --- 5. COMPROBAR SI HAY SESIÓN GUARDADA EN EL MÓVIL ---
  static Future<bool> cargarSesionGuardada() async {
    final prefs = await SharedPreferences.getInstance();
    final tokenGuardado = prefs.getString('token');

    if (tokenGuardado != null && tokenGuardado.isNotEmpty) {
      Sesion.token = tokenGuardado;
      Sesion.rol = prefs.getString('rol');

      obtenerMiPerfil().then((perfil) {
        if (perfil != null) {
          Sesion.rol = perfil['rol'] ?? Sesion.rol;
          Sesion.avatarNotifier.value = perfil['avatar_url'];
        }
      });

      return true;
    }
    return false;
  }

  static bool _mostrandoAvisoCaducidad = false;

  static Future<void> manejarSesionCaducada() async {
    if (_mostrandoAvisoCaducidad) return;
    _mostrandoAvisoCaducidad = true;

    await cerrarSesion();

    await Future.delayed(const Duration(milliseconds: 300));

    final context = navigatorKey.currentContext;
    if (context != null && context.mounted) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Row(
            children: [
              Icon(Icons.lock_clock, color: Color(0xFFE51400)),
              SizedBox(width: 8),
              Expanded(
                child: Text('Sesión caducada', style: TextStyle(fontSize: 18)),
              ),
            ],
          ),
          content: const Text(
            'Llevas mucho tiempo sin iniciar sesión. Por tu seguridad, debes volver a iniciar sesión.',
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE51400),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Iniciar sesión'),
            ),
          ],
        ),
      );
    }

    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
    _mostrandoAvisoCaducidad = false;
  }

  static Future<Map<String, dynamic>?> obtenerMiPerfil() async {
    try {
      // Si la variable rápida está vacía, intentamos recuperarla de la memoria
      if (Sesion.token == null) {
        final prefs = await SharedPreferences.getInstance();
        Sesion.token = prefs.getString('token');
      }

      if (Sesion.token == null) return null; // No hay sesión iniciada

      final url = Uri.parse('$baseUrl/auth/me');
      final response = await http.get(
        url,
        headers: {'Authorization': 'Bearer ${Sesion.token}'},
      );

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // OBTENER TODOS LOS MUNICIPIOS (GET /municipios/, CON TOKEN)
  static Future<List<dynamic>?> obtenerMunicipios() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/municipios/'),
        headers: {
          'Content-Type': 'application/json',
          if (Sesion.token != null && Sesion.token!.isNotEmpty)
            'Authorization': 'Bearer ${Sesion.token}',
        },
      );
      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return null;
      }
      print('❌ Error al obtener municipios: ${response.statusCode}');
      return null;
    } catch (e) {
      print('❌ Error de conexión al obtener municipios: $e');
      return null;
    }
  }

  // Petición para solicitar el envío del código de 6 dígitos al correo
  // Petición para solicitar el envío del código de 6 dígitos al correo
  // Devuelve null si se envió bien, o el mensaje de error si falla (p. ej. email ya registrado)
  static Future<String?> solicitarCodigoVerificacion(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/solicitar-codigo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      if (response.statusCode == 200) {
        return null;
      }
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data['detail'] != null) {
          return data['detail'].toString();
        }
      } catch (_) {}
      return 'Error al enviar el correo de verificación. Revisa el email.';
    } catch (e) {
      print('❌ Error al solicitar código: $e');
      return 'Error de conexión con el servidor.';
    }
  }

  static Future<String?> solicitarRecuperacionContrasena(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/recuperar-contrasena/solicitar'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return null;
      }
      return data['detail']?.toString() ?? 'No se pudo enviar el código.';
    } catch (e) {
      return 'Error de conexión con el servidor.';
    }
  }

  static Future<String?> confirmarRecuperacionContrasena({
    required String email,
    required String codigo,
    required String nuevaContrasena,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/recuperar-contrasena/confirmar'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'codigo': codigo,
          'nueva_contrasena': nuevaContrasena,
        }),
      );
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (response.statusCode == 200) {
        return null;
      }
      return data['detail']?.toString() ??
          'No se pudo restablecer la contraseña.';
    } catch (e) {
      return 'Error de conexión con el servidor.';
    }
  }

  // Petición para comprobar si el código que puso el usuario es válido
  static Future<bool> verificarCodigo(String email, String codigo) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/verificar-codigo'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'codigo': codigo}),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('❌ Error al verificar código: $e');
      return false;
    }
  }

  // Comprueba si el usuario está bloqueado por fallar 5 veces el código de correo
  static Future<String?> comprobarBloqueoVerificacion([String? email]) async {
    final prefs = await SharedPreferences.getInstance();
    final String clave = _claveVerificacion(email ?? '');
    final int ahoraMs = DateTime.now().millisecondsSinceEpoch;
    final int bloqueadoHastaMs = prefs.getInt('${clave}_bloqueado_hasta') ?? 0;

    if (bloqueadoHastaMs > ahoraMs) {
      final int mins = ((bloqueadoHastaMs - ahoraMs) / 60000).ceil();
      return 'Has superado el límite de intentos. Inténtalo de nuevo en $mins min.';
    }

    if (bloqueadoHastaMs > 0 && bloqueadoHastaMs <= ahoraMs) {
      await prefs.remove('${clave}_bloqueado_hasta');
      await prefs.setInt('${clave}_intentos_fallidos', 0);
    }
    return null;
  }

  // Verifica el código y registra al usuario controlando los 5 intentos / 10 min
  static Future<Map<String, dynamic>> verificarYRegistrarConBloqueo({
    required String email,
    required String codigo,
    required String nombreUsuario,
    required String contrasena,
    required String nombre,
    required String apellido1,
    String? apellido2,
    required String sexo,
    required String fechaNacimiento,
  }) async {
    final avisoBloqueo = await comprobarBloqueoVerificacion(email);
    if (avisoBloqueo != null) {
      return {'ok': false, 'bloqueado': true, 'mensaje': avisoBloqueo};
    }

    final prefs = await SharedPreferences.getInstance();
    final String clave = _claveVerificacion(email);
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/verificar-y-registrar'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'codigo': codigo,
          'nombre_usuario': nombreUsuario,
          'contrasena': contrasena,
          'nombre': nombre,
          'apellido1': apellido1,
          'apellido2': (apellido2 != null && apellido2.isNotEmpty)
              ? apellido2
              : null,
          'sexo': sexo,
          'fecha_nacimiento': fechaNacimiento,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        await prefs.remove('${clave}_bloqueado_hasta');
        await prefs.setInt('${clave}_intentos_fallidos', 0);
        return {'ok': true, 'bloqueado': false, 'mensaje': null};
      }

      String detail = 'El código de verificación es incorrecto.';
      try {
        final errorData = jsonDecode(utf8.decode(response.bodyBytes));
        if (errorData['detail'] != null) {
          detail = errorData['detail'].toString();
        }
      } catch (_) {}

      // Si el error es porque el email o usuario ya existen, no lo contamos como código erróneo
      if (detail.contains('ya registrado')) {
        return {'ok': false, 'bloqueado': true, 'mensaje': detail};
      }

      // Si el código ha caducado, devolvemos el mensaje del servidor sin contar intento fallido
      if (detail.toLowerCase().contains('caducado') ||
          detail.toLowerCase().contains('expirado')) {
        return {'ok': false, 'bloqueado': false, 'mensaje': detail};
      }

      final int intentos =
          (prefs.getInt('${clave}_intentos_fallidos') ?? 0) + 1;

      if (response.statusCode == 429 || intentos >= 5) {
        final int finBloqueo =
            DateTime.now().millisecondsSinceEpoch + (10 * 60 * 1000);
        await prefs.setInt('${clave}_bloqueado_hasta', finBloqueo);
        await prefs.setInt('${clave}_intentos_fallidos', 5);
        return {
          'ok': false,
          'bloqueado': true,
          'mensaje': 'Has superado el límite de 5 intentos. Bloqueado durante 10 minutos.',
        };
      }

      await prefs.setInt('${clave}_intentos_fallidos', intentos);
      final int restantes = 5 - intentos;
      return {
        'ok': false,
        'bloqueado': false,
        'mensaje': 'Código incorrecto. Te quedan $restantes intentos.',
      };
    } catch (e) {
      return {
        'ok': false,
        'bloqueado': false,
        'mensaje': 'Error de conexión: $e',
      };
    }
  }

  // OBTENER TODAS LAS FIESTAS SIN FILTRAR (GET /fiestas/todas, CON TOKEN)
  static Future<List<dynamic>?> obtenerTodasLasFiestas() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/fiestas/todas'),
        headers: {
          'Content-Type': 'application/json',
          if (Sesion.token != null && Sesion.token!.isNotEmpty)
            'Authorization': 'Bearer ${Sesion.token}',
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(utf8.decode(response.bodyBytes));
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return null;
      }

      print('❌ Error al obtener todas las fiestas: ${response.statusCode}');
      return null;
    } catch (e) {
      print('❌ Error de conexión al obtener todas las fiestas: $e');
      return null;
    }
  }

  // OBTENER DISTANCIAS Y TIEMPOS POR CARRETERA (POST /rutas/distancias)
  static Future<Map<int, RutaInfo>> obtenerDistanciasCarretera({
    required double origenLat,
    required double origenLon,
    required List<Map<String, dynamic>> destinos,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/rutas/distancias');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          if (Sesion.token != null && Sesion.token!.isNotEmpty)
            'Authorization': 'Bearer ${Sesion.token}',
        },
        body: jsonEncode({
          'origen_lat': origenLat,
          'origen_lon': origenLon,
          'destinos': destinos,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final Map<String, dynamic> rawResultados = data['resultados'] ?? {};
        final Map<int, RutaInfo> mapaRutas = {};

        rawResultados.forEach((key, value) {
          final idMuni = int.tryParse(key);
          if (idMuni != null && value != null) {
            mapaRutas[idMuni] = RutaInfo(
              km: (value['km'] as num).toDouble(),
              minutos: (value['minutos'] as num).toInt(),
            );
          }
        });

        return mapaRutas;
      } else if (response.statusCode == 401) {
        await manejarSesionCaducada();
        return {};
      } else {
        print(
          '❌ Error calculando rutas: ${response.statusCode} ${response.body}',
        );
        return {};
      }
    } catch (e) {
      print('❌ Error de conexión al calcular rutas: $e');
      return {};
    }
  }

  // --- 1. SUBIR AVATAR A SUPABASE STORAGE ---
  static Future<bool> subirAvatarBackend(dynamic imageFile) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final String base64Image = base64Encode(bytes);
      final String dataUrl = 'data:image/jpeg;base64,$base64Image';

      // Guarda la imagen directamente en PostgreSQL vía PUT /auth/me
      return await actualizarAvatarUrl(dataUrl);
    } catch (e) {
      print('❌ Error al procesar y subir avatar: $e');
      return false;
    }
  }

  // --- 2. ACTUALIZAR URL DEL AVATAR EN EL BACKEND ---
  static Future<bool> actualizarAvatarUrl(String avatarUrl) async {
    return await editarPerfil({'avatar_url': avatarUrl});
  }

  // --- 3. ELIMINAR FOTO DE PERFIL ---
  static Future<bool> eliminarAvatar() async {
    return await editarPerfil({'avatar_url': null});
  }

  static Future<bool> eliminarCuenta() async {
    try {
      final url = Uri.parse('$baseUrl/auth/me');
      final r = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${Sesion.token}',
        },
      );
      return r.statusCode == 200;
    } catch (e) {
      print('Error al eliminar cuenta: $e');
      return false;
    }
  }
  //
}
