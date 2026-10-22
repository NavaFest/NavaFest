import 'package:flutter/material.dart';

import 'services/api_service.dart';

class AjustesScreen extends StatefulWidget {
  // Lista de mapas con 'nombre' y 'fecha'
  final List<Map<String, String>>? fiestasConfirmadas;
  const AjustesScreen({super.key, this.fiestasConfirmadas});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  List<Map<String, String>> _misFiestas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarMisAsistencias();
  }

  Future<void> _cargarMisAsistencias() async {
    final asistencias = await ApiService.obtenerMisAsistencias();
    setState(() {
      _misFiestas = asistencias;
      _cargando = false;
    });
  }

  // Datos del perfil (Editables)
  final TextEditingController _nombreController = TextEditingController(
    text: 'Nombre',
  );
  final TextEditingController _apellidosController = TextEditingController(
    text: 'Apellidos',
  );
  final TextEditingController _emailController = TextEditingController(
    text: 'correo@ejemplo.com',
  );
  final TextEditingController _usernameController = TextEditingController(
    text: 'ejemplo_usuario',
  );

  // Controladores para cambio de contraseña
  final TextEditingController _passwordActualController =
      TextEditingController();
  final TextEditingController _passwordNuevaController =
      TextEditingController();

  bool _editandoPerfil = false;

  void _guardarCambiosPerfil() {
    setState(() {
      _editandoPerfil = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Perfil actualizado correctamente.'),
        backgroundColor: Colors.green,
      ),
    );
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
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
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

                // 1. Comprobar que ha escrito las dos
                if (actual.isEmpty || nueva.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Rellena las dos contraseñas')),
                  );
                  return;
                }

                // 2. Mandarlas al backend
                final error = await ApiService.cambiarContrasena(actual, nueva);
                if (!context.mounted) return; // por si se ha cerrado la pantalla mientras esperaba

                if (error == null) {
                  // 3a. Ha ido bien: limpiar, cerrar el dialogo y avisar
                  _passwordActualController.clear();
                  _passwordNuevaController.clear();
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Contraseña modificada con éxito.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  // 3b. Ha fallado: el dialogo sigue abierto y se enseña el error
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

  void _cerrarSesion() {
    // Limpia la pila de navegación y regresa a la pantalla de Login ('/')
    Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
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
            // --- TARJETA DE CABECERA DE USUARIO ---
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

            // --- SECCIÓN ESTADÍSTICAS Y FIESTAS CONFIRMADAS ---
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
                          count: _cargando
                              ? '...'
                              : _misFiestas.length.toString(),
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
                    _cargando
                        ? const Center(child: CircularProgressIndicator())
                        : _misFiestas.isEmpty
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

            // --- SECCIÓN MIS DATOS Y EDICIÓN ---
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
                            if (_editandoPerfil) {
                              _guardarCambiosPerfil();
                            } else {
                              setState(() {
                                _editandoPerfil = true;
                              });
                            }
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

            // --- BOTÓN CAMBIAR CONTRASEÑA ---
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade800,
                  side: BorderSide(color: Colors.red.shade800),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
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

            // --- BOTÓN CERRAR SESIÓN ---
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade800,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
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
