import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../models/pedido_model.dart';
import 'pedido_detalle_screen.dart';

class PedidosScreen extends StatelessWidget {
  const PedidosScreen({super.key});

  // --- NUEVO HELPER: Devuelve un color para cada estado ---
  Color _getColorForEstado(String estado) {
    switch (estado) {
      case 'Pendiente':
        return Colors.blue.shade700;
      case 'En preparación':
        return Colors.orange.shade700;
      case 'En camino':
        return Colors.purple.shade700;
      case 'Completado':
        return Colors.green.shade700;
      case 'Cancelado':
        return Colors.red.shade700;
      default:
        return Colors.grey.shade700;
    }
  }

  @override
  Widget build(BuildContext context) {
    // El admin ve TODOS los pedidos, ordenados
    final pedidosStream = FirebaseFirestore.instance
        .collection('pedidos')
        .orderBy('fecha', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de Pedidos'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: pedidosStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No hay pedidos registrados.'));
          }

          final pedidos = snapshot.data!.docs
              .map((doc) => Pedido.fromFirestore(doc as DocumentSnapshot<Map<String, dynamic>>))
              .toList();

          return ListView.builder(
            itemCount: pedidos.length,
            itemBuilder: (context, index) {
              final pedido = pedidos[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: ListTile(
                  title: Text(pedido.nombreCliente),
                  subtitle: Text(DateFormat('dd/MM/yyyy - hh:mm a').format(pedido.fecha)),
                  trailing: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'S/ ${pedido.total.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      // --- CHIP DE ESTADO AÑADIDO ---
                      Chip(
                        label: Text(pedido.estado, style: const TextStyle(color: Colors.white, fontSize: 10)),
                        backgroundColor: _getColorForEstado(pedido.estado),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4.0),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => PedidoDetalleScreen(pedido: pedido),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}