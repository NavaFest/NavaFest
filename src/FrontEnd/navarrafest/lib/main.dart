import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // <-- 1. Importación obligatoria

import 'login_screen.dart';
import 'register_screen.dart';
import 'main_navegacion_screen.dart';
import 'services/api_service.dart';
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  // 2. Obligatorio para inicializar servicios nativos y de red antes de runApp
  WidgetsFlutterBinding.ensureInitialized();

  // 3. Inicializamos Supabase con tus credenciales y la clave correcta que ya tienes configurada
  await Supabase.initialize(
    url: 'https://pnvrruwquabgfcknvkj.supabase.co',
    anonKey: 'sb_publishable_BZeo-lvx0j8DAiA6IrjH3w_y615ZSDB',
  );

  final bool haySesion = await ApiService.cargarSesionGuardada();

  runApp(NavaFestApp(haySesion: haySesion));
}

class NavaFestApp extends StatelessWidget {
  final bool haySesion;
  const NavaFestApp({super.key, required this.haySesion});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'NavaFest',
      debugShowCheckedModeBanner: false,

      // CONFIGURACIÓN DE IDIOMA ESPAÑOL
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es', 'ES')],
      locale: const Locale('es', 'ES'),

      theme: ThemeData(primarySwatch: Colors.red, useMaterial3: false),

      // Pantalla inicial directa según si hay sesión (sin apilar LoginScreen debajo)
      home: haySesion ? const MainNavigationScreen() : const LoginScreen(),

      // TABLA DE RUTAS NOMBRADAS (sin '/', porque ya usamos 'home')
      routes: {
        '/register': (context) => const RegisterScreen(),
        '/festividades': (context) => const MainNavigationScreen(),
      },
    );
  }
}
