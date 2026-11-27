import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final TextEditingController _birthDateController = TextEditingController();

  String? _selectedSex;
  DateTime? _birthDate;
  bool _cargando = false;

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  bool _esPasswordSegura(String password) {
    return RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,}$').hasMatch(password);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _firstLastNameController.dispose();
    _secondLastNameController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _birthDateController.dispose();
    super.dispose();
  }

  Future<void> _mostrarDialogoCodigoVerificacion(
    String email,
    String usuario,
    String contrasena,
    String nombre,
    String apellido1,
    String apellido2,
    String sexo,
    String fechaNacimiento,
  ) async {
    final resultadoCierre = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoCodigoVerificacion(
        email: email,
        onVerificar: (codigoIngresado) {
          return ApiService.verificarYRegistrarConBloqueo(
            email: email,
            codigo: codigoIngresado,
            nombreUsuario: usuario,
            contrasena: contrasena,
            nombre: nombre,
            apellido1: apellido1,
            apellido2: apellido2,
            sexo: sexo,
            fechaNacimiento: fechaNacimiento,
          );
        },
      ),
    );

    if (!mounted || resultadoCierre == null) return;

    if (resultadoCierre == 'ok') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('¡Cuenta creada y verificada con éxito! 🎉'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else if (resultadoCierre == 'caducado') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'El código ha caducado. Pulsa "Crear cuenta" para solicitar uno nuevo.',
          ),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 5),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(resultadoCierre),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  Future<void> _selectBirthDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      helpText: 'Selecciona tu fecha de nacimiento',
      locale: const Locale('es', 'ES'),
    );
    if (picked != null && picked != _birthDate) {
      setState(() {
        _birthDate = picked;
        _birthDateController.text = _formatDate(picked);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('NavarraFest'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            padding: const EdgeInsets.all(32.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      'assets/icon/icon.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.app_registration_rounded,
                            size: 36,
                            color: Colors.red.shade800,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Crear cuenta',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Completa tus datos para registrarte',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                const SizedBox(height: 28),

                // 1. Campo Nombre
                TextField(
                  controller: _firstNameController,
                  decoration: InputDecoration(
                    labelText: 'Nombre',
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Campo Primer Apellido
                TextField(
                  controller: _firstLastNameController,
                  decoration: InputDecoration(
                    labelText: 'Primer Apellido',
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Campo Segundo Apellido
                TextField(
                  controller: _secondLastNameController,
                  decoration: InputDecoration(
                    labelText: 'Segundo Apellido',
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Fila para Fecha de nacimiento y Sexo
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectBirthDate(context),
                        child: IgnorePointer(
                          child: TextField(
                            controller: _birthDateController,
                            decoration: InputDecoration(
                              labelText: 'Fecha de nac.',
                              hintText: 'dd/mm/aaaa',
                              prefixIcon: Icon(
                                Icons.calendar_today_rounded,
                                color: Colors.red.shade800,
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade100,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.red.shade800,
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedSex,
                        decoration: InputDecoration(
                          labelText: 'Sexo',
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
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: Colors.red.shade800,
                              width: 1.5,
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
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
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Usuario
                TextField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: 'Usuario',
                    prefixIcon: Icon(
                      Icons.person_outline,
                      color: Colors.red.shade800,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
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
                    helperText: 'Mín. 8 caracteres, 1 mayúscula, 1 minúscula y 1 número',
                    helperMaxLines: 2,
                    prefixIcon: Icon(
                      Icons.lock_outline,
                      color: Colors.red.shade800,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Campo Repetir Contraseña
                TextField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Repetir Contraseña',
                    prefixIcon: Icon(
                      Icons.lock_reset_rounded,
                      color: Colors.red.shade800,
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.red.shade800,
                        width: 1.5,
                      ),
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
                          final confirmarContrasena = _confirmPasswordController
                              .text
                              .trim();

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

                          if (!_esPasswordSegura(contrasena)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'La contraseña debe tener al menos 8 caracteres, una mayúscula, una minúscula y un número.',
                                ),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }

                          final avisoBloqueo =
                              await ApiService.comprobarBloqueoVerificacion();
                          if (avisoBloqueo != null) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(avisoBloqueo),
                                  backgroundColor: Colors.red.shade800,
                                ),
                              );
                            }
                            return;
                          }

                          setState(() {
                            _cargando = true;
                          });

                          final fechaPython =
                              '${_birthDate!.year}-${_birthDate!.month.toString().padLeft(2, '0')}-${_birthDate!.day.toString().padLeft(2, '0')}';

                          final errorEnvio =
                              await ApiService.solicitarCodigoVerificacion(
                                email,
                              );

                          if (mounted) {
                            setState(() {
                              _cargando = false;
                            });
                          }

                          if (errorEnvio == null && mounted) {
                            await _mostrarDialogoCodigoVerificacion(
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
                              SnackBar(
                                content: Text(
                                  errorEnvio ?? 'Error al enviar el correo de verificación. Revisa el email.',
                                ),
                                backgroundColor: Colors.red.shade800,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade800,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
    );
  }
}

class _DialogoCodigoVerificacion extends StatefulWidget {
  final String email;
  final Future<Map<String, dynamic>> Function(String codigo) onVerificar;

  const _DialogoCodigoVerificacion({
    required this.email,
    required this.onVerificar,
  });

  @override
  State<_DialogoCodigoVerificacion> createState() =>
      _DialogoCodigoVerificacionState();
}

class _DialogoCodigoVerificacionState
    extends State<_DialogoCodigoVerificacion> {
  static const int _duracionTotalSegundos = 600;

  final List<TextEditingController> _controllers = List.generate(
    6,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());
  final List<FocusNode> _listenerFocusNodes = List.generate(
    6,
    (_) => FocusNode(),
  );

  final Stopwatch _stopwatch = Stopwatch()..start();
  int _segundosRestantes = _duracionTotalSegundos;
  Timer? _timer;
  bool _enviando = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final restantes = _duracionTotalSegundos - _stopwatch.elapsed.inSeconds;
      if (restantes <= 0) {
        _stopwatch.stop();
        t.cancel();
        if (mounted) {
          Navigator.of(context).pop('caducado');
        }
      } else if (mounted) {
        setState(() {
          _segundosRestantes = restantes;
        });
      }
    });
  }

  @override
  void dispose() {
    _stopwatch.stop();
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    for (final lf in _listenerFocusNodes) {
      lf.dispose();
    }
    super.dispose();
  }

  String _formatearTiempo(int totalSegundos) {
    final mins = (totalSegundos ~/ 60).toString().padLeft(2, '0');
    final segs = (totalSegundos % 60).toString().padLeft(2, '0');
    return '$mins:$segs';
  }

  Future<void> _intentarVerificar() async {
    if (_enviando) return;
    final codigoIngresado = _controllers.map((c) => c.text).join();

    if (codigoIngresado.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, introduce los 6 dígitos completos.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _enviando = true);
    try {
      final resultado = await widget.onVerificar(codigoIngresado);
      if (!mounted) return;

      if (resultado['ok'] == true) {
        _stopwatch.stop();
        _timer?.cancel();
        Navigator.of(context).pop('ok');
      } else if (resultado['bloqueado'] == true) {
        _stopwatch.stop();
        _timer?.cancel();
        Navigator.of(context).pop(resultado['mensaje'] ?? 'Bloqueado');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultado['mensaje'] ?? 'Código incorrecto.'),
            backgroundColor: Colors.red,
          ),
        );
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
    } finally {
      if (mounted) {
        setState(() => _enviando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool pocoTiempo = _segundosRestantes <= 60;

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.only(top: 28, left: 24, right: 24),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      title: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.mark_email_read_rounded,
              color: Colors.red.shade800,
              size: 38,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            "Verificación de Correo",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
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
            widget.email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: pocoTiempo ? Colors.red.shade50 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: pocoTiempo
                      ? Colors.red.shade800
                      : Colors.grey.shade700,
                ),
                const SizedBox(width: 6),
                Text(
                  'Caduca en ${_formatearTiempo(_segundosRestantes)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: pocoTiempo
                        ? Colors.red.shade800
                        : Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(6, (index) {
              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 52,
                  child: KeyboardListener(
                    focusNode: _listenerFocusNodes[index],
                    onKeyEvent: (KeyEvent event) {
                      if (event is KeyDownEvent) {
                        if (event.logicalKey == LogicalKeyboardKey.arrowLeft &&
                            index > 0) {
                          _focusNodes[index - 1].requestFocus();
                        } else if (event.logicalKey ==
                                LogicalKeyboardKey.arrowRight &&
                            index < 5) {
                          _focusNodes[index + 1].requestFocus();
                        } else if (event.logicalKey ==
                                LogicalKeyboardKey.backspace &&
                            _controllers[index].text.isEmpty &&
                            index > 0) {
                          _focusNodes[index - 1].requestFocus();
                          _controllers[index - 1].clear();
                        }
                      }
                    },
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textAlign: TextAlign.center,
                      maxLength: 1,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        counterText: "",
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.red.shade800,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (value) {
                        if (value.isNotEmpty && index < 5) {
                          _focusNodes[index + 1].requestFocus();
                        }
                      },
                    ),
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
                onPressed: _enviando ? null : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
                onPressed: _enviando ? null : _intentarVerificar,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade800,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
  }
}
