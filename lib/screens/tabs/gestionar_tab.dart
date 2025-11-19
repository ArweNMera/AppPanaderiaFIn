import 'package:flutter/material.dart';
import '../gestion/gestionar_productos_screen.dart';
import '../gestion/pedidos_screen.dart';
import '../gestion/gestionar_cupones_screen.dart'; // <-- 1. IMPORTAR NUEVA PANTALLA

class GestionarTab extends StatelessWidget {
  const GestionarTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Gestión'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.receipt_long, color: Colors.orange),
              title: const Text('Ver Historial de Pedidos'),
              subtitle: const Text('Revisa todas las compras realizadas'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const PedidosScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit, color: Colors.blue),
              title: const Text('Gestionar Productos'),
              subtitle: const Text('Agrega, edita o elimina productos'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const GestionarProductosScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // --- 2. NUEVO LISTTILE AÑADIDO ---
          Card(
            child: ListTile(
              leading: const Icon(Icons.sell, color: Colors.green),
              title: const Text('Gestionar Cupones'),
              subtitle: const Text('Crea y edita cupones de descuento'),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const GestionarCuponesScreen()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
