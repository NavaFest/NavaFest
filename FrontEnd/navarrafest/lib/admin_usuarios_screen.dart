import 'package:flutter/material.dart';
import 'package:navarrafest/services/admin_service.dart';

import 'admin_screen.dart';

// Lista usuarios admin modernizada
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
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'NavarraFest',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              ' • Admin • Usuarios',
              style: TextStyle(
                fontWeight: FontWeight.w300,
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _cargar,
            tooltip: 'Actualizar',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text(
          'Nuevo usuario',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        onPressed: () => _abrirFormulario(),
      ),
      body: _cuerpo(),
    );
  }

  Widget _cuerpo() {
    if (_cargando) {
      return Center(
        child: CircularProgressIndicator(color: Colors.red.shade800),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Text(
            _error!,
            style: TextStyle(color: Colors.red.shade700, fontSize: 15),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (_usuarios.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline_rounded,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              'No hay usuarios registrados',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: _usuarios.length,
      itemBuilder: (context, i) {
        final u = _usuarios[i];
        final esAdmin = u['rol'] == 'admin';
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
            border: Border.all(color: Colors.grey.shade200, width: 1),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: esAdmin ? Colors.red.shade50 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  esAdmin
                      ? Icons.admin_panel_settings_rounded
                      : Icons.person_rounded,
                  color: esAdmin ? Colors.red.shade800 : Colors.grey.shade700,
                  size: 24,
                ),
              ),
              title: Text(
                u['nombre_usuario'] ?? '',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.black87,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      u['email'] ?? '',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: esAdmin
                                ? Colors.red.shade50
                                : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Rol: ${u['rol']}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: esAdmin
                                  ? Colors.red.shade800
                                  : Colors.blue.shade800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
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
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_rounded,
                          size: 18,
                          color: Colors.black54,
                        ),
                        SizedBox(width: 10),
                        Text('Editar datos'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'rol',
                    child: Row(
                      children: [
                        Icon(
                          Icons.admin_panel_settings_rounded,
                          size: 18,
                          color: Colors.black54,
                        ),
                        SizedBox(width: 10),
                        Text(esAdmin ? 'Quitar admin' : 'Hacer admin'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'eliminar',
                    child: Row(
                      children: [
                        Icon(Icons.delete_rounded, size: 18, color: Colors.red),
                        SizedBox(width: 10),
                        Text(
                          'Eliminar',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Formulario de usuario con cabecera limpia
class FormularioUsuarioScreen extends StatefulWidget {
  final Map<String, dynamic>? usuario;
  const FormularioUsuarioScreen({super.key, this.usuario});

  @override
  State<FormularioUsuarioScreen> createState() =>
      _FormularioUsuarioScreenState();
}

class _FormularioUsuarioScreenState extends State<FormularioUsuarioScreen> {
  final _nombreCtrl = TextEditingController();
  final _apellido1Ctrl = TextEditingController();
  final _apellido2Ctrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _usuarioCtrl = TextEditingController();
  final _contrasenaCtrl = TextEditingController();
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
      _nombreCtrl.text = u['nombre'] ?? '';
      _apellido1Ctrl.text = u['apellido1'] ?? '';
      _apellido2Ctrl.text = u['apellido2'] ?? '';
      _emailCtrl.text = u['email'] ?? '';
      _usuarioCtrl.text = u['nombre_usuario'] ?? '';
      _sexo = u['sexo'];
      if (u['fecha_nacimiento'] != null) {
        _fechaNacimiento = DateTime.parse(u['fecha_nacimiento']);
      }
    }
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _apellido1Ctrl.dispose();
    _apellido2Ctrl.dispose();
    _emailCtrl.dispose();
    _usuarioCtrl.dispose();
    _contrasenaCtrl.dispose();
    super.dispose();
  }

  Future<void> _elegirFecha() async {
    final f = await showDatePicker(
      context: context,
      initialDate: _fechaNacimiento ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: Colors.red.shade800,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (f != null) setState(() => _fechaNacimiento = f);
  }

  Future<void> _guardar() async {
    final datos = <String, dynamic>{
      'nombre': _nombreCtrl.text.trim(),
      'apellido1': _apellido1Ctrl.text.trim(),
      'apellido2': _apellido2Ctrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'nombre_usuario': _usuarioCtrl.text.trim(),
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
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        obscureText: oculto,
        decoration: InputDecoration(
          labelText: texto,
          prefixIcon: Icon(icono, color: Colors.red.shade800, size: 20),
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.red.shade800, width: 1.5),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'NavarraFest',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              ' • Admin • Usuarios',
              style: TextStyle(
                fontWeight: FontWeight.w300,
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade800,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _esNuevo ? 'Crear usuario (admin)' : 'Editar usuario',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _esNuevo
                      ? 'Como administrador, crea un nuevo usuario en el sistema'
                      : 'Modifica los datos del usuario',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                _campo(_nombreCtrl, 'Nombre', Icons.person_rounded),
                _campo(_apellido1Ctrl, 'Primer Apellido', Icons.badge_rounded),
                _campo(
                  _apellido2Ctrl,
                  'Segundo Apellido',
                  Icons.badge_outlined,
                ),

                Row(
                  children: [
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          leading: Icon(
                            Icons.calendar_today_rounded,
                            color: Colors.red.shade800,
                            size: 20,
                          ),
                          title: Text(
                            _fechaNacimiento == null
                                ? 'Fecha de nac.'
                                : fechaVer(_fechaNacimiento!),
                            style: TextStyle(
                              color: _fechaNacimiento == null
                                  ? Colors.grey.shade600
                                  : Colors.black87,
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: _elegirFecha,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        child: DropdownButtonFormField<String>(
                          initialValue: _sexo,
                          decoration: InputDecoration(
                            labelText: 'Sexo',
                            prefixIcon: Icon(
                              Icons.wc_rounded,
                              color: Colors.red.shade800,
                              size: 20,
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade100,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 15,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(
                                color: Colors.red.shade800,
                                width: 1.5,
                              ),
                            ),
                          ),
                          items: ['Masculino', 'Femenino', 'No especificar']
                              .map(
                                (s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(
                                    s,
                                    style: const TextStyle(fontSize: 13),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) => setState(() => _sexo = v),
                        ),
                      ),
                    ),
                  ],
                ),

                _campo(_emailCtrl, 'Correo electrónico', Icons.email_rounded),
                _campo(_usuarioCtrl, 'Usuario', Icons.account_box_rounded),

                if (_esNuevo) ...[
                  _campo(
                    _contrasenaCtrl,
                    'Contraseña',
                    Icons.lock_rounded,
                    oculto: true,
                  ),
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    child: DropdownButtonFormField<String>(
                      initialValue: _rol,
                      decoration: InputDecoration(
                        labelText: 'Rol',
                        prefixIcon: Icon(
                          Icons.admin_panel_settings_rounded,
                          color: Colors.red.shade800,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.red.shade800,
                            width: 1.5,
                          ),
                        ),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'usuario',
                          child: Text('usuario'),
                        ),
                        DropdownMenuItem(value: 'admin', child: Text('admin')),
                      ],
                      onChanged: (v) => setState(() => _rol = v ?? 'usuario'),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 10),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade800,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _guardando ? null : _guardar,
                    child: Text(
                      _guardando
                          ? 'Guardando...'
                          : (_esNuevo ? 'Crear usuario' : 'Guardar cambios'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
