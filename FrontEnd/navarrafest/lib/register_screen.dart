import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart'; 

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _firstLastNameController =
      TextEditingController();
  final TextEditingController _secondLastNameController =
      TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? _selectedSex;
  DateTime? _birthDate;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // Función para abrir el calendario de selección de fecha
  Future<void> _selectBirthDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      helpText: 'Selecciona tu fecha de nacimiento',
      locale: const Locale('es', 'ES'),
    );
    if (picked != null && picked != _birthDate) {
      setState(() {
        _birthDate = picked;
      });
    }
  }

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
          child: Card(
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
                    Icons.app_registration,
                    size: 56,
                    color: Colors.red,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Crear cuenta',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),

                  // 1. Campo Nombre
                  TextField(
                    controller: _firstNameController,
                    decoration: InputDecoration(
                      labelText: 'Nombre',
                      prefixIcon: const Icon(Icons.badge, color: Colors.red),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Campo Primer Apellido
                  TextField(
                    controller: _firstLastNameController,
                    decoration: InputDecoration(
                      labelText: 'Primer Apellido',
                      prefixIcon: const Icon(
                        Icons.badge_outlined,
                        color: Colors.red,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Campo Segundo Apellido
                  TextField(
                    controller: _secondLastNameController,
                    decoration: InputDecoration(
                      labelText: 'Segundo Apellido',
                      prefixIcon: const Icon(
                        Icons.badge_outlined,
                        color: Colors.red,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Fila para Fecha de nacimiento y Sexo
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Selector de Fecha de Nacimiento
                      Expanded(
                        child: InkWell(
                          onTap: () => _selectBirthDate(context),
                          child: IgnorePointer(
                            child: TextField(
                              decoration: InputDecoration(
                                labelText: 'Fecha de nac.',
                                hintText: _birthDate == null
                                    ? 'dd/mm/aaaa'
                                    : _formatDate(_birthDate!),
                                prefixIcon: const Icon(
                                  Icons.calendar_today,
                                  color: Colors.red,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                              ),
                              controller: TextEditingController(
                                text: _birthDate == null
                                    ? ''
                                    : _formatDate(_birthDate!),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Desplegable de Sexo
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedSex,
                          decoration: InputDecoration(
                            labelText: 'Sexo',
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              color: Colors.red,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                          ),
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: 'Masculino',
                              child: Text('Masculino'),
                            ),
                            DropdownMenuItem(
                              value: 'Femenino',
                              child: Text('Femenino'),
                            ),
                            DropdownMenuItem(
                              value: 'No especificar',
                              child: Text('No especificar'),
                            ),
                          ],
                          onChanged: (newValue) {
                            setState(() {
                              _selectedSex = newValue;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // 4. Correo electrónico
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Correo electrónico',
                      prefixIcon: const Icon(Icons.email, color: Colors.red),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Usuario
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
                  const SizedBox(height: 16),

                  // Contraseña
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

// Botón Confirmar Registro
                  ElevatedButton(
                    onPressed: () async {
                      // 1. Recoger los datos de los campos
                      final nombre = _firstNameController.text.trim();
                      final apellido1 = _firstLastNameController.text.trim();
                      final apellido2 = _secondLastNameController.text.trim(); // Puede estar vacío
                      final email = _emailController.text.trim();
                      final usuario = _usernameController.text.trim();
                      final contrasena = _passwordController.text.trim();

                      // 2. Validar campos obligatorios
                      if (nombre.isEmpty || apellido1.isEmpty || email.isEmpty || 
                          usuario.isEmpty || contrasena.isEmpty || _birthDate == null || _selectedSex == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Por favor, rellena todos los campos obligatorios')),
                        );
                        return;
                      }

                      // 3. Formatear la fecha para Python (AAAA-MM-DD)
                      final fechaPython = '${_birthDate!.year}-${_birthDate!.month.toString().padLeft(2, '0')}-${_birthDate!.day.toString().padLeft(2, '0')}';

                      // 4 y 5. Enviar a la base de datos (con la palabra exacta)
                      final exito = await ApiService.registrarUsuario(
                        usuario, email, contrasena, nombre, apellido1, apellido2, _selectedSex!, fechaPython
                      );

                      // 6. Gestionar la respuesta del servidor
                      if (context.mounted) {
                        if (exito) {
                          // Si ha ido bien, mostramos verde y volvemos al Login
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('¡Cuenta creada correctamente! Inicia sesión.'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          Navigator.pop(context);
                        } else {
                          // Si Python rechaza (ej: email repetido), mostramos error
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Error al crear la cuenta (¿Usuario/Email ya existe?)'),
                              backgroundColor: Colors.red.shade800,
                            ),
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
                      'Crear cuenta',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
