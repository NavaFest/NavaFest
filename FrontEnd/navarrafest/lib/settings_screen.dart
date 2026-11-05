import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';
import 'admin_screen.dart';

class AjustesScreen extends StatefulWidget {
  final List<Map<String, dynamic>>? fiestasConfirmadas;
  const AjustesScreen({super.key, this.fiestasConfirmadas});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  List<Map<String, dynamic>> _misFiestas = [];
  bool _cargando = true;
  bool _editandoPerfil = false;

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellidosController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordActualController =
      TextEditingController();
  final TextEditingController _passwordNuevaController =
      TextEditingController();
  final TextEditingController _passwordConfirmarController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _cargarDatosIniciales();
  }

  Future<void> _cargarDatosIniciales() async {
    final perfil = await ApiService.obtenerMiPerfil();
    final asistencias = await ApiService.obtenerMisAsistencias();

    if (perfil != null) {
      Sesion.rol = perfil['rol'];
      setState(() {
        _nombreController.text = perfil['nombre'] ?? '';
        _apellidosController.text =
            '${perfil['apellido1'] ?? ''} ${perfil['apellido2'] ?? ''}'.trim();
        _emailController.text = perfil['email'] ?? '';
        _usernameController.text = perfil['nombre_usuario'] ?? '';
        _misFiestas = asistencias;
        _cargando = false;
      });
    } else {
      if (context.mounted) _cerrarSesion();
    }
  }

  Future<void> _guardarCambiosPerfil() async {
    final apellidos = _apellidosController.text.trim().split(' ');
    final apellido1 = apellidos.isNotEmpty ? apellidos[0] : '';
    final apellido2 = apellidos.length > 1
        ? apellidos.sublist(1).join(' ')
        : '';

    final exito = await ApiService.editarPerfil({
      "nombre": _nombreController.text.trim(),
      "apellido1": apellido1,
      "apellido2": apellido2,
      "email": _emailController.text.trim(),
      "nombre_usuario": _usernameController.text.trim(),
    });

    if (exito) {
      setState(() => _editandoPerfil = false);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perfil actualizado correctamente.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Error. Usuario/Email en uso.'),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  void _mostrarDialogoCambiarPassword() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.only(top: 24, left: 24, right: 24),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 16,
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_reset_rounded,
                  color: Colors.red.shade800,
                ),
              ),
              const SizedBox(width: 12),
              const Text('Cambiar Contraseña', style: TextStyle(fontSize: 18)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _passwordActualController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Contraseña actual',
                  prefixIcon: Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.red.shade800,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordNuevaController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Nueva contraseña',
                  prefixIcon: Icon(
                    Icons.lock_rounded,
                    color: Colors.red.shade800,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passwordConfirmarController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Repetir nueva contraseña',
                  prefixIcon: Icon(
                    Icons.lock_outline_rounded,
                    color: Colors.red.shade800,
                  ),
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _passwordActualController.clear();
                _passwordNuevaController.clear();
                _passwordConfirmarController.clear();
                Navigator.pop(context);
              },
              child: const Text(
                'Cancelar',
                style: TextStyle(
                  color: Colors.grey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade800,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () async {
                final actual = _passwordActualController.text.trim();
                final nueva = _passwordNuevaController.text.trim();
                final confirmar = _passwordConfirmarController.text.trim();

                if (actual.isEmpty || nueva.isEmpty || confirmar.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Por favor, rellena todos los campos.'),
                    ),
                  );
                  return;
                }

                if (nueva != confirmar) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Las nuevas contraseñas no coinciden.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                final error = await ApiService.cambiarContrasena(actual, nueva);
                if (!context.mounted) return;

                if (error == null) {
                  _passwordActualController.clear();
                  _passwordNuevaController.clear();
                  _passwordConfirmarController.clear();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Contraseña modificada con éxito.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text(
                'Guardar',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _cerrarSesion() async {
    await ApiService.cerrarSesion();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        body: Center(
          child: CircularProgressIndicator(color: Colors.red.shade800),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'Perfil y Ajustes',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // TARJETA DE USUARIO PRINCIPAL
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 42,
                        backgroundColor: Colors.red.shade50,
                        child: Icon(
                          Icons.person_outline_rounded,
                          size: 48,
                          color: Colors.red.shade800,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${_nombreController.text} ${_apellidosController.text}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '@${_usernameController.text}',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ESTADÍSTICAS Y FIESTAS
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            color: Colors.red.shade800,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Mis Estadísticas de Fiestas',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.0),
                        child: Divider(height: 1, color: Colors.grey),
                      ),
                      Center(
                        child: _buildStatBox(
                          count: _misFiestas.length.toString(),
                          label: 'Fiestas anotadas',
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Listado de festividades confirmadas:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _misFiestas.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8.0,
                              ),
                              child: Text(
                                'Aún no has confirmado asistencia a ninguna fiesta.',
                                style: TextStyle(
                                  color: Colors.grey[600],
                                  fontStyle: FontStyle.italic,
                                  fontSize: 13,
                                ),
                              ),
                            )
                          : Column(
                              children: _misFiestas
                                  .map(
                                    (fiesta) => Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade50,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: ListTile(
                                        leading: Icon(
                                          Icons.check_circle_rounded,
                                          color: Colors.green.shade600,
                                        ),
                                        title: Text(
                                          fiesta['nombre'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        subtitle: Text(
                                          fiesta['fecha'] ?? '',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                        dense: true,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // DATOS PERSONALES (INCLUYENDO EL BOTÓN DE CAMBIAR CONTRASEÑA AQUÍ)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                color: Colors.red.shade800,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Datos Personales',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: Icon(
                              _editandoPerfil
                                  ? Icons.check_rounded
                                  : Icons.edit_rounded,
                              color: Colors.red.shade800,
                            ),
                            onPressed: () {
                              if (_editandoPerfil) {
                                _guardarCambiosPerfil();
                              } else {
                                setState(() => _editandoPerfil = true);
                              }
                            },
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.0),
                        child: Divider(height: 1, color: Colors.grey),
                      ),
                      TextField(
                        controller: _nombreController,
                        enabled: _editandoPerfil,
                        decoration: InputDecoration(
                          labelText: 'Nombre',
                          prefixIcon: Icon(
                            Icons.person_outline_rounded,
                            color: Colors.red.shade800,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _apellidosController,
                        enabled: _editandoPerfil,
                        decoration: InputDecoration(
                          labelText: 'Apellidos',
                          prefixIcon: Icon(
                            Icons.badge_outlined,
                            color: Colors.red.shade800,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _emailController,
                        enabled: _editandoPerfil,
                        decoration: InputDecoration(
                          labelText: 'Correo electrónico',
                          prefixIcon: Icon(
                            Icons.email_outlined,
                            color: Colors.red.shade800,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _usernameController,
                        enabled: _editandoPerfil,
                        decoration: InputDecoration(
                          labelText: 'Usuario',
                          prefixIcon: Icon(
                            Icons.account_box_outlined,
                            color: Colors.red.shade800,
                          ),
                          filled: true,
                          fillColor: Colors.grey.shade100,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // BOTÓN DE CAMBIAR CONTRASEÑA AQUÍ DENTRO
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red.shade800,
                            side: BorderSide(color: Colors.red.shade200),
                            backgroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.key_rounded, size: 18),
                          label: const Text(
                            'Cambiar Contraseña',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          onPressed: _mostrarDialogoCambiarPassword,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // SECCIÓN DE CONTACTO (CON SÍMBOLO DE CORREO CLÁSICO)
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.mail_outline_rounded,
                            color: Colors.red.shade800,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            '¿Falta tu pueblo o hay algún error?',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Escríbenos para añadir las fiestas de tu localidad o corregir cualquier fecha incorrecta:',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.red.shade200),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // ÍCONO DE CORREO CAMBIADO AQUÍ
                            Icon(
                              Icons.mail_outline_rounded,
                              size: 18,
                              color: Colors.red.shade800,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'navarrafest@gmail.com',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.red.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // BOTÓN DE CERRAR SESIÓN ABAJO DEL TODO
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade800,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      'Cerrar Sesión',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: _cerrarSesion,
                  ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (Sesion.rol == 'admin') ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.admin_panel_settings),
                  label: const Text(
                    'Panel de administración',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen()),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // BOTONES INFERIORES
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade800,
                  side: BorderSide(color: Colors.red.shade800),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.key),
                label: const Text(
                  'Cambiar Contraseña',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatBox({required String count, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey[700],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
