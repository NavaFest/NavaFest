import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:navarrafest/services/api_service.dart';

//admin servicio
class RespuestaAdmin {
  final bool ok;
  final dynamic datos;
  final String? error;

  RespuestaAdmin({required this.ok, this.datos, this.error});
}

class AdminService {
  static Future<RespuestaAdmin> _peticion(
    String metodo,
    String ruta, [
    Map<String, dynamic>? datos,
  ]) async {
    try {
      final url = Uri.parse('${ApiService.baseUrl}$ruta');
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${Sesion.token}',
      };
      final body = datos == null ? null : jsonEncode(datos);

      http.Response r;
      if (metodo == 'GET') {
        r = await http.get(url, headers: headers);
      } else if (metodo == 'POST') {
        r = await http.post(url, headers: headers, body: body);
      } else if (metodo == 'PUT') {
        r = await http.put(url, headers: headers, body: body);
      } else {
        r = await http.delete(url, headers: headers);
      }

      final json = _leerJson(r);
      if (r.statusCode == 200) return RespuestaAdmin(ok: true, datos: json);

      // Corregido el error de sintaxis del print aquí:
      print('Admin $metodo $ruta: ${r.statusCode} ${r.body}');

      return RespuestaAdmin(
        ok: false,
        error: _mensajeError(r.statusCode, json),
      );
    } catch (e) {
      print('Error de conexión (admin): $e');
      return RespuestaAdmin(ok: false, error: 'Error de conexión');
    }
  }

  static dynamic _leerJson(http.Response r) {
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } catch (e) {
      return null;
    }
  }

  //errores
  static String _mensajeError(int codigo, dynamic json) {
    if (codigo == 401) return 'Tu sesión ha caducado, vuelve a iniciar sesión';
    if (codigo == 403) return 'No tienes permisos de administrador';
    if (codigo == 422) return 'Datos incorrectos o incompletos';
    if (json is Map && json['detail'] is String) return json['detail'];
    return 'Error del servidor ($codigo)';
  }

  // Peticiones administrador

  // Nuevo endpoint de estadísticas generales
  static Future<RespuestaAdmin> obtenerEstadisticas() =>
      _peticion('GET', '/admin/estadisticas');

  // usuarios (/admin/usuarios)
  static Future<RespuestaAdmin> listarUsuarios() =>
      _peticion('GET', '/admin/usuarios/');

  static Future<RespuestaAdmin> crearUsuario(Map<String, dynamic> datos) =>
      _peticion('POST', '/admin/usuarios/', datos);

  static Future<RespuestaAdmin> editarUsuario(
    int id,
    Map<String, dynamic> datos,
  ) => _peticion('PUT', '/admin/usuarios/$id', datos);

  static Future<RespuestaAdmin> cambiarRol(int id, String rol) =>
      _peticion('PUT', '/admin/usuarios/$id/rol', {'rol': rol});

  static Future<RespuestaAdmin> eliminarUsuario(int id) =>
      _peticion('DELETE', '/admin/usuarios/$id');

  // fiesta (/admin/fiestas)
  static Future<RespuestaAdmin> listarFiestas() =>
      _peticion('GET', '/fiestas/');

  static Future<RespuestaAdmin> crearFiesta(Map<String, dynamic> datos) =>
      _peticion('POST', '/admin/fiestas/', datos);

  static Future<RespuestaAdmin> editarFiesta(
    int id,
    Map<String, dynamic> datos,
  ) => _peticion('PUT', '/admin/fiestas/$id', datos);

  static Future<RespuestaAdmin> borrarFiesta(int id) =>
      _peticion('DELETE', '/admin/fiestas/$id');

  // municipios (/admin/municipios)
  static Future<RespuestaAdmin> listarMunicipios() =>
      _peticion('GET', '/admin/municipios/');

  static Future<RespuestaAdmin> crearMunicipio(Map<String, dynamic> datos) =>
      _peticion('POST', '/admin/municipios/', datos);

  static Future<RespuestaAdmin> editarMunicipio(
    int id,
    Map<String, dynamic> datos,
  ) => _peticion('PUT', '/admin/municipios/$id', datos);

  static Future<RespuestaAdmin> borrarMunicipio(int id) =>
      _peticion('DELETE', '/admin/municipios/$id');
}
