import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'login_screen.dart';
import 'register_screen.dart';

void main() {
  runApp(const NavarraFestApp());
}

class NavarraFestApp extends StatelessWidget {
  const NavarraFestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NavarraFest',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
      ),
      locale: const Locale('es', 'ES'),
      supportedLocales: const [
        Locale('es', 'ES'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/festividades': (context) => const FestividadesPage(),
      },
    );
  }
}

class MunicipioFiesta {
  const MunicipioFiesta({
    required this.nombre,
    required this.provincia,
    required this.fiestas,
  });

  final String nombre;
  final String provincia;
  final List<String> fiestas;
}

class FestividadesPage extends StatefulWidget {
  const FestividadesPage({super.key});

  @override
  State<FestividadesPage> createState() => _FestividadesPageState();
}

class _FestividadesPageState extends State<FestividadesPage> {
  DateTime _selectedDate = DateTime(2026, 9, 18);

  final Map<String, List<MunicipioFiesta>> _datosMock = {
    '2026-09-18': [
      MunicipioFiesta(
        nombre: 'Pamplona',
        provincia: 'Navarra',
        fiestas: ['San Fermín', 'Concierto de apertura', 'Mercado medieval'],
      ),
      MunicipioFiesta(
        nombre: 'Estella',
        provincia: 'Navarra',
        fiestas: ['Fiestas del centro', 'Verbena nocturna'],
      ),
      MunicipioFiesta(
        nombre: 'Tudela',
        provincia: 'Navarra',
        fiestas: ['Noche de fuegos', 'Banda municipal'],
      ),
    ],
    '2026-09-19': [
      MunicipioFiesta(
        nombre: 'Burlada',
        provincia: 'Navarra',
        fiestas: ['Día del pueblo', 'Gastrofestival'],
      ),
      MunicipioFiesta(
        nombre: 'Huarte',
        provincia: 'Navarra',
        fiestas: ['Fiesta local', 'Concurso de cocina'],
      ),
    ],
    '2026-09-20': [
      MunicipioFiesta(
        nombre: 'Olite',
        provincia: 'Navarra',
        fiestas: ['Festival medieval', 'Recorridos por la villa'],
      ),
    ],
  };

  List<MunicipioFiesta> get _municipiosSeleccionados {
    final key = _formatDateYmd(_selectedDate);
    return _datosMock[key] ?? [];
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2025),
      lastDate: DateTime(2035),
      helpText: 'Selecciona una fecha',
      locale: const Locale('es', 'ES'),
    );

    if (pickedDate == null) return;

    setState(() {
      _selectedDate = pickedDate;
    });
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateYmd(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final municipios = _municipiosSeleccionados;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NavarraFest'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Fecha seleccionada',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today, color: Colors.red),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _formatDate(_selectedDate),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.event),
                          label: const Text('Elegir fecha'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade800,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Municipios con fiestas',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (municipios.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text(
                      'No hay fiestas en esta fecha.',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    itemCount: municipios.length,
                    itemBuilder: (context, index) {
                      final municipio = municipios[index];

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ExpansionTile(
                          leading: const Icon(
                            Icons.location_city,
                            color: Colors.red,
                          ),
                          title: Text(municipio.nombre),
                          subtitle: Text(municipio.provincia),
                          trailing: CircleAvatar(
                            backgroundColor: Colors.red.shade100,
                            child: Text(
                              '${municipio.fiestas.length}',
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          children: municipio.fiestas
                              .map(
                                (fiesta) => ListTile(
                                  leading: const Icon(
                                    Icons.star,
                                    color: Colors.orange,
                                  ),
                                  title: Text(fiesta),
                                ),
                              )
                              .toList(),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}