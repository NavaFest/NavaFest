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
  final TextEditingController _emailRecuperacionController =
      TextEditingController();
  final TextEditingController _codigoRecuperacionController =
      TextEditingController();
  final TextEditingController _nuevaPassRecuperacionController =
      TextEditingController();
  final TextEditingController _confirmarNuevaPassRecuperacionController =
      TextEditingController();
  bool _cargando = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _emailRecuperacionController.dispose();
    _codigoRecuperacionController.dispose();
    _nuevaPassRecuperacionController.dispose();
    _confirmarNuevaPassRecuperacionController.dispose();
    super.dispose();
  }

  bool _esPasswordSegura(String pass) {
    return RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,}$').hasMatch(pass);
  }

  Future<void> _mostrarDialogoOlvidoContrasena() async {
    final textoInicial = _usernameController.text.trim();
    _emailRecuperacionController.text = textoInicial.contains('@')
        ? textoInicial
        : '';
    _codigoRecuperacionController.clear();
    _nuevaPassRecuperacionController.clear();
    _confirmarNuevaPassRecuperacionController.clear();

    bool codigoEnviado = false;
    bool enviando = false;
    String? errorLocal;

    await showDialog(
      context: context,
      barrierDismissible: !enviando,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
              contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '¿Has olvidado tu contraseña?',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      codigoEnviado
                          ? 'Revisa tu bandeja e introduce el código de 6 dígitos junto con tu nueva contraseña dos veces.'
                          : 'Introduce el correo electrónico de tu cuenta y te enviaremos un código de verificación.',
                      style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _emailRecuperacionController,
                      enabled: !codigoEnviado && !enviando,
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
                    if (codigoEnviado) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _codigoRecuperacionController,
                        enabled: !enviando,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: InputDecoration(
                          labelText: 'Código de 6 dígitos',
                          counterText: '',
                          prefixIcon: Icon(
                            Icons.pin_outlined,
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
                      const SizedBox(height: 12),
                      TextField(
                        controller: _nuevaPassRecuperacionController,
                        enabled: !enviando,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Nueva contraseña',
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
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmarNuevaPassRecuperacionController,
                        enabled: !enviando,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: 'Repetir nueva contraseña',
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
                    ],
                    if (errorLocal != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          errorLocal!,
                          style: TextStyle(
                            color: Colors.red.shade800,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: enviando
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ),
                ElevatedButton(
                  onPressed: enviando
                      ? null
                      : () async {
                          final email = _emailRecuperacionController.text
                              .trim();
                          if (email.isEmpty || !email.contains('@')) {
                            setModalState(() {
                              errorLocal =
                                  'Introduce un correo electrónico válido.';
                            });
                            return;
                          }

                          if (!codigoEnviado) {
                            setModalState(() {
                              enviando = true;
                              errorLocal = null;
                            });

                            final error =
                                await ApiService.solicitarRecuperacionContrasena(
                                  email,
                                );

                            if (!dialogContext.mounted) return;
                            setModalState(() {
                              enviando = false;
                              if (error == null) {
                                codigoEnviado = true;
                              } else {
                                errorLocal = error;
                              }
                            });
                            return;
                          }

                          final codigo = _codigoRecuperacionController.text
                              .trim();
                          final nuevaPass = _nuevaPassRecuperacionController
                              .text
                              .trim();
                          final confirmarNuevaPass =
                              _confirmarNuevaPassRecuperacionController.text
                                  .trim();

                          if (codigo.length < 6) {
                            setModalState(() {
                              errorLocal =
                                  'Introduce el código de 6 dígitos completo.';
                            });
                            return;
                          }

                          if (nuevaPass != confirmarNuevaPass) {
                            setModalState(() {
                              errorLocal =
                                  'Las contraseñas no coinciden. Verifícalas.';
                            });
                            return;
                          }

                          if (!_esPasswordSegura(nuevaPass)) {
                            setModalState(() {
                              errorLocal = 'La contraseña debe tener al menos 8 caracteres, una mayúscula, una minúscula y un número.';
                            });
                            return;
                          }

                          setModalState(() {
                            enviando = true;
                            errorLocal = null;
                          });

                          final errorConfirmar =
                              await ApiService.confirmarRecuperacionContrasena(
                                email: email,
                                codigo: codigo,
                                nuevaContrasena: nuevaPass,
                              );

                          if (!dialogContext.mounted) return;
                          setModalState(() => enviando = false);

                          if (errorConfirmar == null) {
                            Navigator.of(dialogContext).pop();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Contraseña actualizada. Ya puedes iniciar sesión.',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } else {
                            setModalState(() {
                              errorLocal = errorConfirmar;
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade800,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: enviando
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          codigoEnviado ? 'Restablecer' : 'Enviar código',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'NavarraFest',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: Colors.red.shade800,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            24.0,
            24.0,
            24.0,
            24.0 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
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
                            borderRadius: BorderRadius.circular(20),
                            child: Image.asset(
                              'assets/icon/icon.png',
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(
                                  Icons.festival_rounded,
                                  size: 44,
                                  color: Colors.red.shade800,
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Inicia sesión para continuar',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 32),

                        TextField(
                          controller: _usernameController,
                          decoration: InputDecoration(
                            labelText: 'Usuario o Correo',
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

                        TextField(
                          controller: _passwordController,
                          obscureText: true,
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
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
                        const SizedBox(height: 6),

                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _cargando
                                ? null
                                : _mostrarDialogoOlvidoContrasena,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              '¿Has olvidado tu contraseña?',
                              style: TextStyle(
                                color: Colors.red.shade800,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),

                        ElevatedButton(
                          onPressed: _cargando
                              ? null
                              : () async {
                                  final usuario = _usernameController.text
                                      .trim();
                                  final contrasena = _passwordController.text
                                      .trim();

                                  if (usuario.isEmpty || contrasena.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Rellena todos los campos',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  setState(() {
                                    _cargando = true;
                                  });

                                  final errorLogin = await ApiService.login(
                                    usuario,
                                    contrasena,
                                  );

                                  if (mounted) {
                                    setState(() {
                                      _cargando = false;
                                    });
                                  }

                                  if (errorLogin == null) {
                                    if (context.mounted) {
                                      Navigator.pushNamedAndRemoveUntil(
                                        context,
                                        '/festividades',
                                        (route) => false,
                                      );
                                    }
                                  } else {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(errorLogin),
                                          backgroundColor: Colors.red.shade800,
                                        ),
                                      );
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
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
                                  'Iniciar Sesión',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 14.0,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 0,
                      children: [
                        Text(
                          '¿Todavía no tienes cuenta?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () {
                            Navigator.pushNamed(context, '/register');
                          },
                          child: Text(
                            'Crear cuenta',
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              color: Colors.red.shade800,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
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
