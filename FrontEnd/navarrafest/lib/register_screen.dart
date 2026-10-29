import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/services.dart';

import 'dart:convert';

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
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  String? _selectedSex;
  DateTime? _birthDate;
  bool _cargando = false;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // MODAL MODERNO CON 6 BLOQUES INDEPENDIENTES
  void _mostrarDialogoCodigoVerificacion(
    String email,
    String usuario,
    String contrasena,
    String nombre,
    String apellido1,
    String apellido2,
    String sexo,
    String fechaNacimiento,
  ) {
    final List<TextEditingController> controllers = List.generate(
      6,
      (index) => TextEditingController(),
    );
    final List<FocusNode> focusNodes = List.generate(6, (index) => FocusNode());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            void _onTextChanged(String value, int index) {
              if (value.isNotEmpty && index < 5) {
                focusNodes[index + 1].requestFocus();
              } else if (value.isEmpty && index > 0) {
                focusNodes[index - 1].requestFocus();
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              titlePadding: const EdgeInsets.only(top: 24, left: 24, right: 24),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
              actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),

              title: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mark_email_read_rounded,
                      color: Color(0xFFC62828),
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Verificación de Correo",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),

              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Hemos enviado un código de 6 dígitos a:",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    email,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Fila con los 6 bloques independientes separados por un espacio fijo
                  // Fila con los 6 bloques independientes mejorados con navegación por flechas y borrado inteligente
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 42,
                        height: 52,
                        child: KeyboardListener(
                          focusNode: FocusNode(), // Nodo auxiliar para escuchar teclas físicas/especiales
                          onKeyEvent: (KeyEvent event) {
                            // Detectar cuando se pulsa una tecla (KeyDownEvent)
                            if (event is KeyDownEvent) {
                              // Si pulsa FLECHA IZQUIERDA y no estamos en la primera celda
                              if (event.logicalKey ==
                                      LogicalKeyboardKey.arrowLeft &&
                                  index > 0) {
                                focusNodes[index - 1].requestFocus();
                              }
                              // Si pulsa FLECHA DERECHA y no estamos en la última celda
                              else if (event.logicalKey ==
                                      LogicalKeyboardKey.arrowRight &&
                                  index < 5) {
                                focusNodes[index + 1].requestFocus();
                              }
                              // Si pulsa BACKSPACE (Borrar) en una celda vacía, retrocede al anterior
                              else if (event.logicalKey ==
                                      LogicalKeyboardKey.backspace &&
                                  controllers[index].text.isEmpty &&
                                  index > 0) {
                                focusNodes[index - 1].requestFocus();
                                // Opcional: limpiar también la celda anterior al retroceder
                                controllers[index - 1].clear();
                              }
                            }
                          },
                          child: TextField(
                            controller: controllers[index],
                            focusNode: focusNodes[index],
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textAlign: TextAlign.center,
                            maxLength: 1,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            decoration: InputDecoration(
                              counterText: "",
                              filled: true,
                              fillColor: Colors.grey[100],
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                  color: Color(0xFFC62828),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              // Salto automático al escribir un número
                              if (value.isNotEmpty && index < 5) {
                                focusNodes[index + 1].requestFocus();
                              }
                            },
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),

              actions: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          "Cancelar",
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          // Unimos los 6 dígitos introducidos
                          String codigoIngresado = controllers
                              .map((c) => c.text)
                              .join();

                          if (codigoIngresado.length < 6) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Por favor, introduce los 6 dígitos completos.',
                                ),
                                backgroundColor: Colors.orange,
                              ),
                            );
                            return;
                          }

                          try {
                            // 1. Validar código con el backend (/auth/verificar-codigo)
                            final respuestaVerificacion = await http.post(
                              Uri.parse(
                                'https://navafest.onrender.com/auth/verificar-codigo',
                              ),
                              headers: {'Content-Type': 'application/json'},
                              body: jsonEncode({
                                'email': email,
                                'codigo': codigoIngresado,
                              }),
                            );

                            if (respuestaVerificacion.statusCode == 200) {
                              Navigator.of(context).pop(); // Cierra el diálogo

                              // 2. Registrar usuario en la base de datos (/auth/registro)
                              final respuestaRegistro = await http.post(
                                Uri.parse(
                                  'https://navafest.onrender.com/auth/registro',
                                ),
                                headers: {'Content-Type': 'application/json'},
                                body: jsonEncode({
                                  'nombre_usuario': usuario,
                                  'email': email,
                                  'contrasena': contrasena,
                                  'nombre': nombre,
                                  'apellido1': apellido1,
                                  'apellido2': apellido2.isNotEmpty
                                      ? apellido2
                                      : null,
                                  'sexo': sexo,
                                  'fecha_nacimiento': fechaNacimiento,
                                }),
                              );

                              if (respuestaRegistro.statusCode == 200 ||
                                  respuestaRegistro.statusCode == 201) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        '¡Cuenta creada y verificada con éxito! 🎉',
                                      ),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                  Navigator.pop(
                                    context,
                                  ); // Vuelve atrás / Login
                                }
                              } else {
                                final errorData = jsonDecode(
                                  respuestaRegistro.body,
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        errorData['detail'] ??
                                            'Error al registrar el usuario.',
                                      ),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            } else {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'El código de verificación es incorrecto.',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error de conexión: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC62828),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          "Verificar",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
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

                  //Campo Repetir Contraseña
                  TextField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Repetir Contraseña',
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: Colors.red,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Botón Confirmar Registro
                  ElevatedButton(
                    onPressed: _cargando
                        ? null
                        : () async {
                            final nombre = _firstNameController.text.trim();
                            final apellido1 = _firstLastNameController.text
                                .trim();
                            final apellido2 = _secondLastNameController.text
                                .trim();
                            final email = _emailController.text.trim();
                            final usuario = _usernameController.text.trim();
                            final contrasena = _passwordController.text.trim();
                            final confirmarContrasena =
                                _confirmPasswordController.text.trim();

                            if (nombre.isEmpty ||
                                apellido1.isEmpty ||
                                email.isEmpty ||
                                usuario.isEmpty ||
                                contrasena.isEmpty ||
                                confirmarContrasena.isEmpty ||
                                _birthDate == null ||
                                _selectedSex == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Por favor, rellena todos los campos obligatorios',
                                  ),
                                ),
                              );
                              return;
                            }

                            if (contrasena != confirmarContrasena) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Las contraseñas no coinciden. Verifícalas.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            setState(() {
                              _cargando = true;
                            });

                            final fechaPython =
                                '${_birthDate!.year}-${_birthDate!.month.toString().padLeft(2, '0')}-${_birthDate!.day.toString().padLeft(2, '0')}';

                            final envioExitoso =
                                await ApiService.solicitarCodigoVerificacion(
                                  email,
                                );

                            if (mounted) {
                              setState(() {
                                _cargando = false;
                              });
                            }

                            if (envioExitoso && mounted) {
                              _mostrarDialogoCodigoVerificacion(
                                email,
                                usuario,
                                contrasena,
                                nombre,
                                apellido1,
                                apellido2,
                                _selectedSex!,
                                fechaPython,
                              );
                            } else if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Error al enviar el correo de verificación. Revisa el email.',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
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
                    child: _cargando
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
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
