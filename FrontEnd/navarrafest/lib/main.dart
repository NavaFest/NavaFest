import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'login_screen.dart';
import 'register_screen.dart';
import 'fiestas_lista_screen.dart';

void main() {
  runApp(const NavaFestApp());
}

class NavaFestApp extends StatelessWidget {
  const NavaFestApp({Key? key}) : super(key: key);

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
