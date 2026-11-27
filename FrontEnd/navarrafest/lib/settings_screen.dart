import 'dart:convert'; // Necesario para base64Decode / base64Encode

import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:image_picker/image_picker.dart';

import 'admin_screen.dart';
import 'login_screen.dart';

class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key, required List<dynamic> fiestasConfirmadas});

  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  bool _cargando = true;
  bool _editandoPerfil = false;
  String?
  _avatarUrl; // Almacenará el texto Base64 o la URL antigua si existiera

  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _apellido1Controller = TextEditingController();
  final TextEditingController _apellido2Controller = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordActualController =
      TextEditingController();
  final TextEditingController _passwordNuevaController =
      TextEditingController();
  final TextEditingController _passwordConfirmarController =
      TextEditingController();

  bool _esPasswordSegura(String pass) {
    return RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d).{8,}$').hasMatch(pass);
  }

  @override
  void initState() {
    super.initState();
    _cargarDatosPerfil();
  }

  Future<void> _cargarDatosPerfil() async {
    final perfil = await ApiService.obtenerMiPerfil();

    if (perfil != null) {
      Sesion.rol = perfil['rol'];
      Sesion.avatarNotifier.value = perfil['avatar_url'];
      if (mounted) {
        setState(() {
          _nombreController.text = perfil['nombre'] ?? '';
          _apellido1Controller.text = perfil['apellido1'] ?? '';
          _apellido2Controller.text = perfil['apellido2'] ?? '';
          _usernameController.text = perfil['nombre_usuario'] ?? '';
          _avatarUrl = perfil['avatar_url'];
          _cargando = false;
        });
      }
    } else {
      if (mounted) _cerrarSesion();
    }
  }

  Future<void> _guardarCambiosPerfil() async {
    final apellido1 = _apellido1Controller.text.trim();
    final apellido2 = _apellido2Controller.text.trim();

    final exito = await ApiService.editarPerfil({
      "nombre": _nombreController.text.trim(),
      "apellido1": apellido1,
      "apellido2": apellido2.isEmpty ? null : apellido2,
      "nombre_usuario": _usernameController.text.trim(),
    });

    if (!mounted) return;

    if (exito) {
      setState(() => _editandoPerfil = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil actualizado correctamente.'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Error. Usuario en uso.'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  Future<void> _enviarCorreoSoporte() async {
    final String destinatario = 'navarrafest@gmail.com';
    final String asunto = Uri.encodeComponent(
      "Añadir o corregir fiesta en NavarraFest",
    );
    final String cuerpo = Uri.encodeComponent(
      "Hola, me gustaría aportar la siguiente información para las fiestas de mi localidad:",
    );

    final Uri gmailWebUrl = Uri.parse(
      'https://mail.google.com/mail/?view=cm&fs=1&to=$destinatario&su=$asunto&body=$cuerpo',
    );

    final Uri mailtoUrl = Uri.parse(
      'mailto:$destinatario?subject=$asunto&body=$cuerpo',
    );

    final bool esDispositivoMovil =
        !kIsWeb ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;

    // En ordenador (Web escritorio) abrimos Gmail Web directamente
    if (!esDispositivoMovil) {
      await launchUrl(gmailWebUrl, mode: LaunchMode.externalApplication);
      return;
    }

    // En iPhone / Android (Web móvil o App nativa) lanzamos mailto: para abrir la app de correo con el mensaje
    try {
      final bool lanzado = await launchUrl(
        mailtoUrl,
        mode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );

      if (!lanzado) {
        await launchUrl(gmailWebUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(gmailWebUrl, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo abrir la aplicación de correo.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _mostrarDialogoCambiarPassword() {
    String? errorLocal;
    bool guardando = false;

    showDialog(
      context: context,
      barrierDismissible: !guardando,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setModalState) {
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
                  const Text(
                    'Cambiar Contraseña',
                    style: TextStyle(fontSize: 18),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _passwordActualController,
                      enabled: !guardando,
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
                      enabled: !guardando,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Nueva contraseña',
                        helperText: 'Mín. 8 caracteres, 1 mayúscula, 1 minúscula y 1 número',
                        helperMaxLines: 2,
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
                      enabled: !guardando,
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
                    if (errorLocal != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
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
                  onPressed: guardando
                      ? null
                      : () {
                          _passwordActualController.clear();
                          _passwordNuevaController.clear();
                          _passwordConfirmarController.clear();
                          Navigator.pop(dialogContext);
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
                  onPressed: guardando
                      ? null
                      : () async {
                          final actual = _passwordActualController.text.trim();
                          final nueva = _passwordNuevaController.text.trim();
                          final confirmar = _passwordConfirmarController.text
                              .trim();

                          if (actual.isEmpty ||
                              nueva.isEmpty ||
                              confirmar.isEmpty) {
                            setModalState(() {
                              errorLocal =
                                  'Por favor, rellena todos los campos.';
                            });
                            return;
                          }

                          if (nueva != confirmar) {
                            setModalState(() {
                              errorLocal =
                                  'Las nuevas contraseñas no coinciden.';
                            });
                            return;
                          }

                          if (!_esPasswordSegura(nueva)) {
                            setModalState(() {
                              errorLocal = 'La contraseña debe tener al menos 8 caracteres, una mayúscula, una minúscula y un número.';
                            });
                            return;
                          }

                          setModalState(() {
                            guardando = true;
                            errorLocal = null;
                          });

                          final error = await ApiService.cambiarContrasena(
                            actual,
                            nueva,
                          );

                          if (!dialogContext.mounted) return;
                          setModalState(() => guardando = false);

                          if (error == null) {
                            _passwordActualController.clear();
                            _passwordNuevaController.clear();
                            _passwordConfirmarController.clear();
                            Navigator.pop(dialogContext);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Contraseña modificada con éxito.',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          } else {
                            setModalState(() {
                              errorLocal = error;
                            });
                          }
                        },
                  child: guardando
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Guardar',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Menú para elegir Cámara o Galería
  void _mostrarOpcionesAvatar() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Actualizar Foto de Perfil',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Icon(
                  Icons.camera_alt_rounded,
                  color: Colors.red.shade800,
                ),
                title: const Text('Hacer una foto'),
                onTap: () {
                  Navigator.pop(context);
                  _seleccionarImagen(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Icon(
                  Icons.photo_library_rounded,
                  color: Colors.red.shade800,
                ),
                title: const Text('Elegir de la galería'),
                onTap: () {
                  Navigator.pop(context);
                  _seleccionarImagen(ImageSource.gallery);
                },
              ),
              if (_avatarUrl != null && _avatarUrl!.isNotEmpty) ...[
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                  ),
                  title: const Text(
                    'Eliminar foto actual',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _eliminarFotoPerfil();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Selección de imagen y conversión directa a Base64
  Future<void> _seleccionarImagen(ImageSource origen) async {
    final ImagePicker picker = ImagePicker();
    final XFile? imagen = await picker.pickImage(
      source: origen,
      maxWidth: 600, // Reducimos tamaño para que sea súper ligero
      maxHeight: 600,
      imageQuality: 80,
    );

    if (imagen != null) {
      final bytes = await imagen.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'La imagen es demasiado pesada. El límite es 5 MB.',
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() => _cargando = true);

      // Enviamos la imagen a tu propio backend de FastAPI
      final bool exito = await ApiService.subirAvatarBackend(imagen);

      if (exito) {
        // Recargamos los datos del perfil para pintar la nueva foto
        await _cargarDatosPerfil();
        Sesion.avatarNotifier.value = _avatarUrl;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Foto de perfil actualizada con éxito!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        setState(() => _cargando = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al subir la imagen al servidor.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _eliminarFotoPerfil() async {
    setState(() => _cargando = true);
    final exito = await ApiService.eliminarAvatar();
    if (!mounted) return;

    if (exito) {
      setState(() {
        _avatarUrl = null;
        _cargando = false;
      });
      Sesion.avatarNotifier.value = null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto de perfil eliminada.'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      setState(() => _cargando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al eliminar la foto.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _cerrarSesion() async {
    await ApiService.cerrarSesion();
    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _confirmarEliminarCuenta() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.red.shade800,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Eliminar cuenta',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.red.shade100),
                      ),
                      child: Text(
                        'Este cambio es irreversible. Se eliminará tu cuenta y todos tus datos de forma permanente en la base de datos.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: Colors.grey.shade800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.grey.shade700,
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Cancelar',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red.shade800,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Eliminar',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmar != true) return;

    setState(() => _cargando = true);
    final ok = await ApiService.eliminarCuenta();
    if (!mounted) return;
    setState(() => _cargando = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cuenta eliminada de forma permanente.'),
          backgroundColor: Colors.green,
        ),
      );
      await ApiService.cerrarSesion();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('No se pudo eliminar la cuenta.'),
          backgroundColor: Colors.red.shade800,
        ),
      );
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
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text(
                'NavarraFest',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(
                ' • Perfil y Ajustes',
                style: TextStyle(
                  fontWeight: FontWeight.w300,
                  fontSize: 16,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 40.0),
        child: Align(
          alignment: Alignment.topCenter,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Tarjeta superior con soporte para Base64 y NetworkImage
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: _mostrarOpcionesAvatar,
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 45,
                              backgroundColor: Colors.red.shade50,
                              // Renderizado inteligente compatible con Base64 o URLs antiguas
                              backgroundImage:
                                  (_avatarUrl != null && _avatarUrl!.isNotEmpty)
                                  ? (_avatarUrl!.startsWith('data:image') ||
                                            !_avatarUrl!.startsWith('http'))
                                        ? MemoryImage(
                                            base64Decode(
                                              _avatarUrl!.contains(',')
                                                  ? _avatarUrl!.split(',').last
                                                  : _avatarUrl!,
                                            ),
                                          ) as ImageProvider
                                        : NetworkImage(_avatarUrl!)
                                              as ImageProvider
                                  : null,
                              child: (_avatarUrl == null || _avatarUrl!.isEmpty)
                                  ? Icon(
                                      Icons.person_outline_rounded,
                                      size: 50,
                                      color: Colors.red.shade800,
                                    )
                                  : null,
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade800,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.camera_alt_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${_nombreController.text} ${_apellido1Controller.text} ${_apellido2Controller.text}'
                            .trim(),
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

                // 2. Datos Personales
                Container(
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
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
                            Icons.badge_outlined,
                            color: Colors.red.shade800,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Datos Personales',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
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
                        controller: _apellido1Controller,
                        enabled: _editandoPerfil,
                        decoration: InputDecoration(
                          labelText: 'Primer apellido',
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
                        controller: _apellido2Controller,
                        enabled: _editandoPerfil,
                        decoration: InputDecoration(
                          labelText: 'Segundo apellido',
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
                      const SizedBox(height: 12),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16.0),
                        child: Divider(height: 1),
                      ),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              187,
                              16,
                              16,
                            ),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.delete_forever_rounded,
                            size: 19,
                          ),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Eliminar Cuenta',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.5,
                              ),
                            ),
                          ),
                          onPressed: _confirmarEliminarCuenta,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Sección de Contacto
                Container(
                  padding: const EdgeInsets.all(20.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2.0),
                            child: Icon(
                              Icons.mail_outline_rounded,
                              color: Colors.red.shade800,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              '¿Falta tu pueblo o hay algún error?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                height: 1.25,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pulsa el bóton para enviarnos un correo y añadir las fiestas de tu localidad o corregir cualquier dato incorrecto:',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: _enviarCorreoSoporte,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.red.shade200),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.send_rounded,
                                size: 18,
                                color: Colors.red.shade800,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Enviar correo a navarrafest@gmail.com',
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red.shade800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 4. Panel de administración (si es admin)
                if (Sesion.rol == 'admin') ...[
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade800,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 18,
                      ),
                      label: const Text(
                        'Panel de administración',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AdminScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // 5. Botón de cerrar sesión
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 225, 64, 64),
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
