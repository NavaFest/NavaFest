import 'package:flutter/material.dart';
import 'package:navarrafest/services/admin_service.dart';

import 'admin_screen.dart';

//lista usuarios admin
class AdminUsuariosScreen extends StatefulWidget {
  const AdminUsuariosScreen({super.key});

  @override
  State<AdminUsuariosScreen> createState() => _AdminUsuariosScreenState();
}

class _AdminUsuariosScreenState extends State<AdminUsuariosScreen> {
  List<dynamic> _usuarios = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    final r = await AdminService.listarUsuarios();
    if (!mounted) return;
    setState(() {
      _cargando = false;
      if (r.ok) {
        _usuarios = r.datos;
      } else {
        _error = r.error;
      }
    });
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? usuario]) async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FormularioUsuarioScreen(usuario: usuario),
      ),
    );
    if (guardado == true) _cargar();
  }

  Future<void> _cambiarRol(Map<String, dynamic> u) async {
    final nuevoRol = u['rol'] == 'admin' ? 'usuario' : 'admin';
    final r = await AdminService.cambiarRol(u['id_usuario'], nuevoRol);
    if (!mounted) return;
    if (r.ok) {
      mostrarAviso(context, '${u['nombre_usuario']} ahora es $nuevoRol');
      _cargar();
    } else {
      mostrarAviso(context, r.error!, ok: false);
    }
  }

  Future<void> _eliminar(Map<String, dynamic> u) async {
    final seguro = await confirmarBorrado(
      context,
      '¿Eliminar a ${u['nombre_usuario']}?',
      'También se borrarán sus asistencias. No se puede deshacer.',
    );
    if (!seguro) return;

    final r = await AdminService.eliminarUsuario(u['id_usuario']);
    if (!mounted) return;
    if (r.ok) {
      mostrarAviso(
        context,
        'Usuario eliminado (${r.datos['asistencias_borradas']} asistencias borradas)',
      );
      _cargar();
    } else {
      mostrarAviso(context, r.error!, ok: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _cargar),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.red.shade800,
        onPressed: () => _abrirFormulario(),
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator(color: Colors.red));
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: const TextStyle(color: Colors.red)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _usuarios.length,
      itemBuilder: (context, i) {
        final u = _usuarios[i];
        final esAdmin = u['rol'] == 'admin';
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: esAdmin
                  ? Colors.red.shade800
                  : Colors.red.shade100,
              child: Icon(
                esAdmin ? Icons.admin_panel_settings : Icons.person,
                color: esAdmin ? Colors.white : Colors.red.shade800,
              ),
            ),
            title: Text(
              u['nombre_usuario'],
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${u['email']}\nRol: ${u['rol']}'),
            isThreeLine: true,
            trailing: PopupMenuButton<String>(
              onSelected: (opcion) {
                if (opcion == 'editar') {
                  _abrirFormulario(u);
                } else if (opcion == 'rol') {
                  _cambiarRol(u);
                } else {
                  _eliminar(u);
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'editar',
                  child: Text('Editar datos'),
                ),
                PopupMenuItem(
                  value: 'rol',
                  child: Text(esAdmin ? 'Quitar admin' : 'Hacer admin'),
                ),
                const PopupMenuItem(
                  value: 'eliminar',
                  child: Text('Eliminar', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class FormularioUsuarioScreen extends StatefulWidget {
  final Map<String, dynamic>? usuario;
  const FormularioUsuarioScreen({super.key, this.usuario});

  @override
  State<FormularioUsuarioScreen> createState() =>
      _FormularioUsuarioScreenState();
}

class _FormularioUsuarioScreenState extends State<FormularioUsuarioScreen> {
  final _usuarioCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _contrasenaCtrl = TextEditingController();
  final _nombreCtrl = TextEditingController();
  final _apellido1Ctrl = TextEditingController();
  final _apellido2Ctrl = TextEditingController();
  String? _sexo;
  DateTime? _fechaNacimiento;
  String _rol = 'usuario';
  bool _guardando = false;

  bool get _esNuevo => widget.usuario == null;

  @override
  void initState() {
    super.initState();
    final u = widget.usuario;
    if (u != null) {
      _usuarioCtrl.text = u['nombre_usuario'] ?? '';
      _emailCtrl.text = u['email'] ?? '';
      _nombreCtrl.text = u['nombre'] ?? '';
      _apellido1Ctrl.text = u['apellido1'] ?? '';
      _apellido2Ctrl.text = u['apellido2'] ?? '';
      _sexo = u['sexo'];
      if (u['fecha_nacimiento'] != null) {
        _fechaNacimiento = DateTime.parse(u['fecha_nacimiento']);
      }
    }
  }

  @override
  void dispose() {
    _usuarioCtrl.dispose();
    _emailCtrl.dispose();
    _contrasenaCtrl.dispose();
    _nombreCtrl.dispose();
    _apellido1Ctrl.dispose();
    _apellido2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (f != null) setState(() => _fechaNacimiento = f);
  }

  Future<void> _guardar() async {
    final datos = <String, dynamic>{
      'nombre_usuario': _usuarioCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'nombre': _nombreCtrl.text.trim(),
      'apellido1': _apellido1Ctrl.text.trim(),
      'apellido2': _apellido2Ctrl.text.trim(),
      'sexo': _sexo,
      'fecha_nacimiento': _fechaNacimiento == null
          ? null
          : fechaApi(_fechaNacimiento!),
    };

    if (_esNuevo) {
      datos['contrasena'] = _contrasenaCtrl.text.trim();
      datos['rol'] = _rol;
      if (datos.values.any((v) => v == null || v.toString().isEmpty)) {
        mostrarAviso(context, 'Rellena todos los campos', ok: false);
        return;
      }
    } else {
      datos.removeWhere((k, v) => v == null || v.toString().isEmpty);
    }

    setState(() => _guardando = true);
    final r = _esNuevo
        ? await AdminService.crearUsuario(datos)
        : await AdminService.editarUsuario(
            widget.usuario!['id_usuario'],
            datos,
          );
    if (!mounted) return;
    setState(() => _guardando = false);

    if (r.ok) {
      mostrarAviso(
        context,
        _esNuevo ? 'Usuario creado' : 'Usuario actualizado',
      );
      Navigator.pop(context, true);
    } else {
      mostrarAviso(context, r.error!, ok: false);
    }
  }

  Widget _campo(
    TextEditingController c,
    String texto,
    IconData icono, {
    bool oculto = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: oculto,
        decoration: InputDecoration(labelText: texto, prefixIcon: Icon(icono)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_esNuevo ? 'Nuevo usuario' : 'Editar usuario'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _campo(_usuarioCtrl, 'Usuario', Icons.account_box),
          _campo(_emailCtrl, 'Correo electrónico', Icons.email),
          if (_esNuevo)
            _campo(_contrasenaCtrl, 'Contraseña', Icons.lock, oculto: true),
          _campo(_nombreCtrl, 'Nombre', Icons.person),
          _campo(_apellido1Ctrl, 'Primer apellido', Icons.badge),
          _campo(_apellido2Ctrl, 'Segundo apellido', Icons.badge),
          DropdownButtonFormField<String>(
            initialValue: _sexo,
            decoration: const InputDecoration(
              labelText: 'Sexo',
              prefixIcon: Icon(Icons.wc),
            ),
            items: [
              'Masculino',
              'Femenino',
              'No especificar',
            ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setState(() => _sexo = v),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.cake),
            title: Text(
              _fechaNacimiento == null
                  ? 'Fecha de nacimiento'
                  : fechaVer(_fechaNacimiento!),
            ),
            trailing: const Icon(Icons.calendar_month),
            onTap: _elegirFecha,
          ),
          if (_esNuevo) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _rol,
              decoration: const InputDecoration(
                labelText: 'Rol',
                prefixIcon: Icon(Icons.admin_panel_settings),
              ),
              items: const [
                DropdownMenuItem(value: 'usuario', child: Text('usuario')),
                DropdownMenuItem(value: 'admin', child: Text('admin')),
              ],
              onChanged: (v) => setState(() => _rol = v ?? 'usuario'),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade800,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _guardando ? null : _guardar,
            child: Text(
              _guardando ? 'Guardando...' : 'Guardar',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
