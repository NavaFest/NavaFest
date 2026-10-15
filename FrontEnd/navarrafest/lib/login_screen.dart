import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NavarraFest'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              const SizedBox(height: 20),
              // Tarjeta principal con sombras y bordes suaves
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.account_circle,
                        size: 64,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Iniciar Sesión',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Campo Usuario
                      TextField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: 'Usuario',
                          prefixIcon: const Icon(Icons.person, color: Colors.red),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Campo Contraseña
                      TextField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(Icons.lock, color: Colors.red),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Botón Entrar
                      ElevatedButton(
                        onPressed: () async {
                          // 1. Capturamos el texto escrito
                          final usuario = _usernameController.text.trim();
                          final contrasena = _passwordController.text.trim();

                          // 2. Validamos que no estén vacíos
                          if (usuario.isEmpty || contrasena.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Rellena todos los campos')),
                            );
                            return;
                          }

                          // 3. Enviamos los datos a Python
                          final exito = await ApiService.login(usuario, contrasena);

                          // 4. Si es correcto, cambiamos de pantalla
                          if (exito) {
                            if (context.mounted) {
                              Navigator.pushReplacementNamed(context, '/festividades');
                            }
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Usuario o contraseña incorrectos')),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade800,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Iniciar Sesión',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Bloque inferior para registro
              Card(
                elevation: 2,
                color: Colors.red.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      const Text(
                        '¿Todavía no tienes una cuenta?',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, '/register');
                        },
                        icon: const Icon(Icons.person_add, color: Colors.red),
                        label: const Text('Crear cuenta'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade800,
                          side: BorderSide(color: Colors.red.shade800),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30), 

              // 🟢 BOTÓN INSERCIÓN (NUEVO)
              ElevatedButton.icon(
                onPressed: () async {
                  await ApiService.insertarMunicipioPrueba("Pamplona / Iruña");
                },
                icon: const Icon(Icons.add_location_alt),
                label: const Text('1. Probar Inserción (Pamplona)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700, 
                  foregroundColor: Colors.white
                ),
              ),

              const SizedBox(height: 10),

              // 🟣 BOTÓN CONSULTA (NUEVO)
              ElevatedButton.icon(
                onPressed: () async {
                  await ApiService.consultarMunicipiosPrueba();
                },
                icon: const Icon(Icons.list_alt),
                label: const Text('2. Probar Consulta (Listar)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo.shade700, 
                  foregroundColor: Colors.white
                ),
              ),
              
            ],
          ),
        ),
      ),
    );
  }
}