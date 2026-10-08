import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // Importante para el calendario en español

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

      // CONFIGURACIÓN DE IDIOMA ESPAÑOL (Lunes a Domingo)
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('es', 'ES')],
      locale: const Locale('es', 'ES'),

      theme: ThemeData(primarySwatch: Colors.red, useMaterial3: false),
      home: const ListaFiestasScreen(),
    );
  }
}
