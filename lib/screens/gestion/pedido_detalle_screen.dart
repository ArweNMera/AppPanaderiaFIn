import 'dart:async'; // <-- Importar Timer
import 'package:flutter/material.dart';
import 'package:pandelicia/models/pedido_model.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PedidoDetalleScreen extends StatefulWidget {
  final Pedido pedido;
  const PedidoDetalleScreen({super.key, required this.pedido});

  @override
  State<PedidoDetalleScreen> createState() => _PedidoDetalleScreenState();
}

class _PedidoDetalleScreenState extends State<PedidoDetalleScreen> {
  Timer? _deliverySimulationTimer;

  @override
  void dispose() {
    _deliverySimulationTimer?.cancel(); // Detener simulación si salimos
    super.dispose();
  }

  // --- FUNCIÓN: Actualizar estado del pedido en Firestore ---
  Future<void> _actualizarEstado(BuildContext context, String nuevoEstado) async {
    try {
      await FirebaseFirestore.instance
          .collection('pedidos')
          .doc(widget.pedido.id)
          .update({'estado': nuevoEstado});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Estado actualizado'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error al actualizar: $e'),
            backgroundColor: Colors.red),
      );
    }
  }

  // --- FUNCIÓN: Simular entrega en vivo (para pruebas DEMO) ---
  void _iniciarSimulacionDelivery() {
    _deliverySimulationTimer?.cancel();

    // 1️⃣ Coordenadas base (puedes reemplazar por valores reales)
    final panaderiaLat = -12.044108459624857;
    final panaderiaLng = -75.22928574957004;
    final clienteLat = -12.045; // (idealmente, del cliente)
    final clienteLng = -75.235;

    int pasoActual = 0;
    const totalPasos = 10;

    // 2️⃣ Documento único del delivery por pedido
    final deliveryDocId = 'delivery_${widget.pedido.id}';
    final deliveryRef =
        FirebaseFirestore.instance.collection('ubicaciones').doc(deliveryDocId);

    // 3️⃣ Simula movimiento cada 3 segundos
    _deliverySimulationTimer =
        Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (pasoActual > totalPasos) {
        timer.cancel();
        await deliveryRef.delete();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Entrega completada'),
              backgroundColor: Colors.blue),
        );
        return;
      }

      double t = pasoActual / totalPasos;
      double lat = panaderiaLat + (clienteLat - panaderiaLat) * t;
      double lng = panaderiaLng + (clienteLng - panaderiaLng) * t;

      await deliveryRef.set({
        'lat': lat,
        'lng': lng,
        'tipo': 'delivery',
        'pedidoId': widget.pedido.id,
        'timestamp': FieldValue.serverTimestamp(),
      });

      pasoActual++;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Simulación de entrega iniciada...'),
          backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pedido = widget.pedido;
    final bool isDelivery = pedido.deliveryMethod == 'delivery';

    return Scaffold(
      appBar: AppBar(
        title: Text('Pedido #${pedido.id?.substring(0, 6) ?? ''}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- 1. RESUMEN DEL PEDIDO ---
            Text('Resumen del Pedido',
                style: Theme.of(context).textTheme.titleLarge),
            const Divider(),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: const Text('Fecha del Pedido'),
                    subtitle:
                        Text(DateFormat('dd/MM/yyyy - hh:mm a').format(pedido.fecha)),
                  ),
                  ListTile(
                    title: const Text('Estado Actual'),
                    subtitle: Text(
                      pedido.estado,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ),
                  ListTile(
                    title: const Text('Total Pagado'),
                    subtitle: Text(
                      'S/ ${pedido.total.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  if (pedido.couponCode != null)
                    ListTile(
                      title: const Text('Cupón Usado'),
                      subtitle: Text(
                        '${pedido.couponCode} (-S/ ${pedido.discount?.toStringAsFixed(2)})',
                        style: const TextStyle(color: Colors.green),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // --- 2. INFORMACIÓN DEL CLIENTE ---
            Text('Información del Cliente',
                style: Theme.of(context).textTheme.titleLarge),
            const Divider(),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person),
                    title: const Text('Nombre'),
                    subtitle: Text(pedido.nombreCliente),
                  ),
                  ListTile(
                    leading: const Icon(Icons.phone),
                    title: const Text('Teléfono'),
                    subtitle: Text(pedido.telefonoCliente),
                  ),
                  ListTile(
                    leading: const Icon(Icons.delivery_dining),
                    title: const Text('Método de Entrega'),
                    subtitle: Text(isDelivery
                        ? 'Entrega a Domicilio'
                        : 'Recoger en Tienda'),
                  ),
                  if (isDelivery)
                    ListTile(
                      leading: const Icon(Icons.home),
                      title: const Text('Dirección de Entrega'),
                      subtitle:
                          Text(pedido.direccionCliente ?? 'No especificada'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // --- 3. PRODUCTOS DEL PEDIDO ---
            Text('Productos (${pedido.productos.length})',
                style: Theme.of(context).textTheme.titleLarge),
            const Divider(),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pedido.productos.length,
              itemBuilder: (context, index) {
                final item = pedido.productos[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text('${item.quantity}x')),
                    title: Text(item.producto.nombre),
                    subtitle: Text(
                        'S/ ${item.producto.precio.toStringAsFixed(2)} c/u'),
                    trailing: Text('S/ ${item.subtotal.toStringAsFixed(2)}'),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // --- 4. ACTUALIZAR ESTADO ---
            Text('Actualizar Estado',
                style: Theme.of(context).textTheme.titleLarge),
            const Divider(),
            DropdownButtonFormField<String>(
              value: pedido.estado,
              decoration: const InputDecoration(
                labelText: 'Cambiar estado del pedido',
                border: OutlineInputBorder(),
              ),
              items: [
                'Pendiente',
                'En preparación',
                'En camino',
                'Completado',
                'Cancelado'
              ]
                  .map((estado) =>
                      DropdownMenuItem(value: estado, child: Text(estado)))
                  .toList(),
              onChanged: (nuevoEstado) {
                if (nuevoEstado != null && nuevoEstado != pedido.estado) {
                  _actualizarEstado(context, nuevoEstado);
                }
              },
            ),

            // --- 5. BOTÓN DE SIMULACIÓN DE DELIVERY (DEMO) ---
            if (pedido.estado == 'En camino' && isDelivery)
              Padding(
                padding: const EdgeInsets.only(top: 16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.delivery_dining),
                    label: const Text('Simular Entrega (DEMO)'),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white),
                    onPressed: _iniciarSimulacionDelivery,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
