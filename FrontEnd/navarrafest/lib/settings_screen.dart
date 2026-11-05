import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';
import 'admin_screen.dart';

class AjustesScreen extends StatefulWidget {
  final List<Map<String, String>>? fiestasConfirmadas;
  const AjustesScreen({super.key, this.fiestasConfirmadas});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  List<Map<String, String>> _misFiestas = [];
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

  // Descarga perfil y fiestas al mismo tiempo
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
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text('Cambiar Contraseña'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _passwordActualController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Contraseña actual',
                  prefixIcon: Icon(Icons.lock_outline, color: Colors.red),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordNuevaController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña',
                  prefixIcon: Icon(Icons.lock, color: Colors.red),
                ),
              ),
              const SizedBox(height: 12),
              // 👇 NUEVO CAMPO DE CONFIRMACIÓN
              TextField(
                controller: _passwordConfirmarController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Repetir nueva contraseña',
                  prefixIcon: Icon(Icons.lock, color: Colors.red),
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
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade800,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final actual = _passwordActualController.text.trim();
                final nueva = _passwordNuevaController.text.trim();
                final confirmar = _passwordConfirmarController.text.trim();

                // 1. Comprobar que no hay campos vacíos
                if (actual.isEmpty || nueva.isEmpty || confirmar.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Por favor, rellena todos los campos.'),
                    ),
                  );
                  return;
                }

                // 2. Validar que la nueva contraseña y su confirmación coincidan
                if (nueva != confirmar) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Las nuevas contraseñas no coinciden.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                // 3. Si coinciden, llamar a la API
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
              child: const Text('Guardar'),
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
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Colors.red)),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil y Ajustes'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // TARJETA DE USUARIO
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.red.shade100,
                      child: Icon(
                        Icons.person,
                        size: 50,
                        color: Colors.red.shade800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_nombreController.text} ${_apellidosController.text}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '@${_usernameController.text}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ESTADÍSTICAS Y FIESTAS
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.bar_chart, color: Colors.red.shade800),
                        const SizedBox(width: 8),
                        const Text(
                          'Mis Estadísticas de Fiestas',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatBox(
                          count: _misFiestas.length.toString(),
                          label: 'Fiestas anotadas',
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Listado de festividades confirmadas:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _misFiestas.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Text(
                              'Aún no has confirmado asistencia a ninguna fiesta.',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          )
                        : Column(
                            children: _misFiestas
                                .map(
                                  (fiesta) => ListTile(
                                    leading: const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                    ),
                                    title: Text(
                                      fiesta['nombre'] ?? '',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    subtitle: Text(
                                      fiesta['fecha'] ?? '',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    dense: true,
                                  ),
                                )
                                .toList(),
                          ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // DATOS PERSONALES
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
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
                            const SizedBox(width: 8),
                            const Text(
                              'Datos Personales',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: Icon(
                            _editandoPerfil ? Icons.check : Icons.edit,
                            color: Colors.red.shade800,
                          ),
                          onPressed: () {
                            if (_editandoPerfil)
                              _guardarCambiosPerfil();
                            else
                              setState(() => _editandoPerfil = true);
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    TextField(
                      controller: _nombreController,
                      enabled: _editandoPerfil,
                      decoration: const InputDecoration(
                        labelText: 'Nombre',
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _apellidosController,
                      enabled: _editandoPerfil,
                      decoration: const InputDecoration(
                        labelText: 'Apellidos',
                        prefixIcon: Icon(Icons.badge),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _emailController,
                      enabled: _editandoPerfil,
                      decoration: const InputDecoration(
                        labelText: 'Correo electrónico',
                        prefixIcon: Icon(Icons.email),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _usernameController,
                      enabled: _editandoPerfil,
                      decoration: const InputDecoration(
                        labelText: 'Usuario',
                        prefixIcon: Icon(Icons.account_box),
                      ),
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
                onPressed: _mostrarDialogoCambiarPassword,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.logout),
                label: const Text(
                  'Cerrar Sesión',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: _cerrarSesion,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox({required String count, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        children: [
          Text(
            count,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
//
