import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:navarrafest/services/api_service.dart';

import 'fiestas_lista_screen.dart';
import 'como_llegar_screen.dart';
import 'mis_fiestas_screen.dart';
import 'settings_screen.dart';

// Añadimos una variable estática temporal en Sesion para compartir el avatar al instante
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  String? _avatarUrl;
  bool _cargandoAvatar = true;

  @override
  void initState() {
    super.initState();
    _sincronizarAvatar();
  }

  // Consultamos el perfil mediante tu ApiService para sacar la foto actual
  Future<void> _sincronizarAvatar() async {
    final perfil = await ApiService.obtenerMiPerfil();
    if (perfil != null && mounted) {
      setState(() {
        _avatarUrl = perfil['avatar_url'];
        _cargandoAvatar = false;
      });
    } else {
      if (mounted) {
        setState(() {
          _cargandoAvatar = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      const ListaFiestasScreen(), // 0. Inicio
      const MisFiestasScreen(), // 1. Mis fiestas
      const ComoLlegarScreen(), // 2. Cómo llegar
      const AjustesScreen(fiestasConfirmadas: []), // 3. Perfil
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
              // Si pulsamos la pestaña de perfil, recargamos el avatar por si se cambió allí
              if (index == 3) {
                _sincronizarAvatar();
              }
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: Colors.red.shade800,
          unselectedItemColor: Colors.grey.shade600,
          selectedFontSize: 11,
          unselectedFontSize: 10,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.celebration_outlined),
              activeIcon: Icon(Icons.celebration_rounded),
              label: 'Mis fiestas',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.directions_outlined),
              activeIcon: Icon(Icons.directions_rounded),
              label: 'Cómo llegar',
            ),
            BottomNavigationBarItem(
              icon: ValueListenableBuilder<String?>(
                valueListenable: Sesion.avatarNotifier,
                builder: (context, avatarUrl, _) {
                  final tieneAvatar = avatarUrl != null && avatarUrl.isNotEmpty;
                  return CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: tieneAvatar
                        ? (avatarUrl.startsWith('data:image') ||
                                  !avatarUrl.startsWith('http'))
                              ? MemoryImage(
                                  base64Decode(
                                    avatarUrl.contains(',')
                                        ? avatarUrl.split(',').last
                                        : avatarUrl,
                                  ),
                                ) as ImageProvider
                              : NetworkImage(avatarUrl) as ImageProvider
                        : null,
                    child: !tieneAvatar
                        ? const Icon(Icons.person, size: 16, color: Colors.grey)
                        : null,
                  );
                },
              ),
              activeIcon: ValueListenableBuilder<String?>(
                valueListenable: Sesion.avatarNotifier,
                builder: (context, avatarUrl, _) {
                  final tieneAvatar = avatarUrl != null && avatarUrl.isNotEmpty;
                  return CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.red.shade100,
                    backgroundImage: tieneAvatar
                        ? (avatarUrl.startsWith('data:image') ||
                                  !avatarUrl.startsWith('http'))
                              ? MemoryImage(
                                  base64Decode(
                                    avatarUrl.contains(',')
                                        ? avatarUrl.split(',').last
                                        : avatarUrl,
                                  ),
                                ) as ImageProvider
                              : NetworkImage(avatarUrl) as ImageProvider
                        : null,
                    child: !tieneAvatar
                        ? const Icon(Icons.person, size: 16, color: Colors.red)
                        : null,
                  );
                },
              ),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}
