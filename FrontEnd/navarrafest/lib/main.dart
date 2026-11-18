import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // <-- 1. Importación obligatoria

import 'login_screen.dart';
import 'register_screen.dart';
import 'fiestas_lista_screen.dart';

void main() async {
  // 2. Obligatorio para inicializar servicios nativos y de red antes de runApp
  WidgetsFlutterBinding.ensureInitialized();

  // 3. Inicializamos Supabase con tus credenciales y la clave correcta que ya tienes configurada
  await Supabase.initialize(
    url: 'https://pnvrruwquabgfcknvkj.supabase.co',
    anonKey: 'sb_publishable_BZeo-lvx0j8DAiA6IrjH3w_y615ZSDB',
  );

  runApp(const NavaFestApp());
}

class NavaFestApp extends StatelessWidget {
  const NavaFestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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

      // Ruta inicial al abrir la app
      initialRoute: '/',

      // TABLA DE RUTAS NOMBRADAS
      routes: {
        '/': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/festividades': (context) => const ListaFiestasScreen(),
      },
    );
  }
}
