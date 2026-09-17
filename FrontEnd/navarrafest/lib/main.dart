import 'package:flutter/material.dart';

void main() {
  runApp(const NavarraFestApp());
}

class NavarraFestApp extends StatelessWidget {
  const NavarraFestApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NavarraFest',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
      ),
      home: const EventosPage(),
    );
  }
}

class Evento {
  Evento({required this.nombre, required this.lugar, required this.hora});

  final String nombre;
  final String lugar;
  final String hora;
  bool favorito = false;
}

class EventosPage extends StatefulWidget {
  const EventosPage({super.key});

  @override
  State<EventosPage> createState() => _EventosPageState();
}

class _EventosPageState extends State<EventosPage> {
  final List<Evento> _eventos = [
    Evento(nombre: 'Concierto de apertura', lugar: 'Plaza del Castillo', hora: '20:00'),
    Evento(nombre: 'Encierro', lugar: 'Calle Estafeta', hora: '08:00'),
    Evento(nombre: 'Fuegos artificiales', lugar: 'Ciudadela', hora: '23:00'),
    Evento(nombre: 'Mercado artesanal', lugar: 'Casco Viejo', hora: '11:00'),
  ];

  void _toggleFavorito(int index) {
    setState(() {
      _eventos[index].favorito = !_eventos[index].favorito;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NavarraFest')),
      body: ListView.builder(
        itemCount: _eventos.length,
        itemBuilder: (context, index) {
          final evento = _eventos[index];
          return ListTile(
            leading: const Icon(Icons.event),
            title: Text(evento.nombre),
            subtitle: Text('${evento.lugar} · ${evento.hora}'),
            trailing: IconButton(
              icon: Icon(
                evento.favorito ? Icons.favorite : Icons.favorite_border,
                color: evento.favorito ? Colors.red : null,
              ),
              onPressed: () => _toggleFavorito(index),
            ),
          );
        },
      ),
    );
  }
}
