import 'package:flutter/material.dart';

import 'admin_usuarios_screen.dart';
import 'admin_fiestas_screen.dart';

//panel administrador
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de administración'),
        backgroundColor: Colors.red.shade800,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _opcion(
              context,
              Icons.people,
              'Gestionar usuarios',
              'Crear, editar, cambiar rol y eliminar',
              const AdminUsuariosScreen(),
            ),
            const SizedBox(height: 16),
            _opcion(
              context,
              Icons.celebration,
              'Gestionar fiestas',
              'Crear, editar y borrar fiestas',
              const AdminFiestasScreen(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _opcion(
    BuildContext context,
    IconData icono,
    String titulo,
    String subtitulo,
    Widget pantalla,
  ) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 12,
        ),
        leading: Icon(icono, size: 36, color: Colors.red.shade800),
        title: Text(
          titulo,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitulo),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => pantalla),
        ),
      ),
    );
  }
}

void mostrarAviso(BuildContext context, String texto, {bool ok = true}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(texto),
      backgroundColor: ok ? Colors.green : Colors.red,
    ),
  );
}

//confirmar borrado
Future<bool> confirmarBorrado(
  BuildContext context,
  String titulo,
  String texto,
) async {
  final respuesta = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(titulo),
      content: Text(texto),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade800,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Borrar'),
        ),
      ],
    ),
  );
  return respuesta == true;
}

String fechaVer(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String fechaApi(DateTime d) => d.toIso8601String().substring(0, 10);
