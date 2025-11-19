import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:timeline_tile/timeline_tile.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../models/pedido_model.dart';
import '../utils/constants.dart';
import 'mapa_tracking_screen.dart';

class MisPedidosScreen extends StatelessWidget {
  const MisPedidosScreen({super.key});

  /// Abre Google Maps con navegación a la tienda en Huancayo
  Future<void> _launchGoogleMaps() async {
    const String latitud = "$kPanaderiaLat";
    const String longitud = "$kPanaderiaLng";
    
    final Uri directionsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitud,$longitud&travelmode=driving',
    );

    try {
      if (await canLaunchUrl(directionsUrl)) {
        await launchUrl(directionsUrl, mode: LaunchMode.externalApplication);
      } else {
        throw 'No se pudo abrir Google Maps';
      }
    } catch (e) {
      debugPrint('❌ Error abriendo Google Maps: $e');
    }
  }

  /// Abre Waze con navegación a la tienda
  Future<void> _launchWaze() async {
    final Uri wazeUrl = Uri.parse(
      'https://waze.com/ul?ll=$kPanaderiaLat,$kPanaderiaLng&navigate=yes',
    );

    try {
      if (await canLaunchUrl(wazeUrl)) {
        await launchUrl(wazeUrl, mode: LaunchMode.externalApplication);
      } else {
        debugPrint('⚠️ Waze no está instalado');
      }
    } catch (e) {
      debugPrint('❌ Error abriendo Waze: $e');
    }
  }

  /// Muestra opciones de navegación en un bottom sheet
  void _mostrarOpcionesNavegacion(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.store, color: Colors.brown, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '🥖 PanDelicia',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Huancayo - Plaza Constitución',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 30),
            
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.directions, color: Colors.green),
              ),
              title: const Text('Abrir en Google Maps'),
              subtitle: const Text('Navegación paso a paso'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _launchGoogleMaps();
              },
            ),
            
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFFF3E0),
                child: Icon(Icons.explore, color: Colors.orange),
              ),
              title: const Text('Abrir en Waze'),
              subtitle: const Text('Con alertas de tráfico'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _launchWaze();
              },
            ),
            
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = Provider.of<AuthProvider>(context).user?.uid;

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Mis Pedidos'),
          backgroundColor: Colors.brown.shade700,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 16),
              const Text(
                'Inicia sesión para ver tus pedidos',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    final pedidosStream = FirebaseFirestore.instance
        .collection('pedidos')
        .where('clienteId', isEqualTo: userId)
        .orderBy('fecha', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('📦 Mis Pedidos'),
        centerTitle: true,
        backgroundColor: Colors.brown.shade700,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: pedidosStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text('Error: ${snapshot.error}'),
                ],
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 100, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text(
                    'Aún no has realizado ningún pedido',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '¡Empieza a pedir deliciosos panes!',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            );
          }

          final pedidos = snapshot.data!.docs
              .map((doc) => Pedido.fromFirestore(doc as DocumentSnapshot<Map<String, dynamic>>))
              .toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: pedidos.length,
            itemBuilder: (context, index) {
              return _buildPedidoCard(context, pedidos[index]);
            },
          );
        },
      ),
    );
  }

  Widget _buildPedidoCard(BuildContext context, Pedido pedido) {
    final formatFecha = DateFormat('dd/MM/yyyy - hh:mm a');
    final allSteps = ['Pendiente', 'En preparación', 'En camino', 'Completado'];

    int currentStep = allSteps.indexOf(pedido.estado);
    if (currentStep == -1) currentStep = 0;
    bool isCancelado = pedido.estado == 'Cancelado';
    bool isCompletado = pedido.estado == 'Completado';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      child: Card(
        elevation: 4,
        margin: const EdgeInsets.only(bottom: 16.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          backgroundColor: Colors.grey.shade50,
          collapsedBackgroundColor: Colors.white,
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _getStatusColor(pedido.estado).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getStatusIcon(pedido.estado),
              color: _getStatusColor(pedido.estado),
              size: 20,
            ),
          ),
          // ✅ FIX: Título más compacto
          title: Text(
            'Pedido #${pedido.id!.substring(0, 8)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          // ✅ FIX: Subtitle simplificado
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(
                  pedido.deliveryMethod == 'delivery' 
                      ? Icons.delivery_dining 
                      : Icons.store,
                  size: 13,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    pedido.deliveryMethod == 'delivery' ? 'Delivery' : 'Recojo',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'S/ ${pedido.total.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),
          // ✅ FIX: Trailing más compacto
          trailing: SizedBox(
            width: 80,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('dd/MM/yy').format(pedido.fecha),
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _getStatusColor(pedido.estado),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    pedido.estado,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          children: [
            // ✅ FIX: Contenido con SingleChildScrollView
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Timeline de estado
                  if (isCancelado)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.cancel, color: Colors.red, size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pedido Cancelado',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Tu pedido fue cancelado',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (isCompletado)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green, size: 28),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '¡Pedido Completado!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                    fontSize: 14,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Esperamos que hayas disfrutado tu pedido',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text(
                            'Estado del pedido:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        ..._buildTimeline(context, allSteps, currentStep),
                      ],
                    ),

                  const SizedBox(height: 12),

                  // Botón contextual de mapa
                  _buildContextualMapButton(context, pedido),

                  const Divider(thickness: 1, height: 20),

                  // Lista de productos
                  const Text(
                    '🛒 Productos:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...pedido.productos.map(
                    (item) => Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2,
                        ),
                        leading: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.brown.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${item.quantity}x',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.brown,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          item.producto.nombre,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        trailing: Text(
                          'S/ ${item.subtotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Total
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.brown.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'S/ ${pedido.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContextualMapButton(BuildContext context, Pedido pedido) {
    if (pedido.deliveryMethod == 'delivery' && pedido.estado == 'En camino') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          icon: const Icon(Icons.delivery_dining, size: 20),
          label: const Text(
            'Seguir mi Pedido en Vivo',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 2,
          ),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MapaTrackingScreen(pedidoId: pedido.id!),
              ),
            );
          },
        ),
      );
    }

    if (pedido.deliveryMethod == 'pickup' &&
        (pedido.estado == 'Pendiente' || pedido.estado == 'En preparación')) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          icon: const Icon(Icons.store, size: 20),
          label: const Text(
            'Cómo Llegar a la Tienda',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.brown.shade700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 2,
          ),
          onPressed: () => _mostrarOpcionesNavegacion(context),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  List<Widget> _buildTimeline(BuildContext context, List<String> steps, int currentStep) {
    return List.generate(steps.length, (index) {
      final step = steps[index];
      bool isCompleted = index < currentStep;
      bool isCurrent = index == currentStep;
      bool isFirst = index == 0;
      bool isLast = index == steps.length - 1;

      Color indicatorColor = isCompleted
          ? Colors.green
          : (isCurrent ? Colors.brown.shade700 : Colors.grey.shade300);
      Color lineColor = isCompleted ? Colors.green : Colors.grey.shade300;
      
      Widget indicatorChild = isCompleted
          ? const Icon(Icons.check, color: Colors.white, size: 12)
          : (isCurrent
              ? const Icon(Icons.radio_button_checked, color: Colors.white, size: 12)
              : const SizedBox());

      return TimelineTile(
        alignment: TimelineAlign.start,
        isFirst: isFirst,
        isLast: isLast,
        beforeLineStyle: LineStyle(color: lineColor, thickness: 2.5),
        indicatorStyle: IndicatorStyle(
          width: 24,
          height: 24,
          color: indicatorColor,
          indicator: Container(
            decoration: BoxDecoration(
              color: indicatorColor,
              shape: BoxShape.circle,
            ),
            child: Center(child: indicatorChild),
          ),
        ),
        endChild: Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 20, top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                step,
                style: TextStyle(
                  fontWeight: (isCurrent || isCompleted) 
                      ? FontWeight.bold 
                      : FontWeight.normal,
                  color: (isCurrent || isCompleted) 
                      ? Colors.black87 
                      : Colors.grey,
                  fontSize: 13,
                ),
              ),
              if (isCurrent)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Estado actual',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.brown.shade700,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }

  Color _getStatusColor(String estado) {
    switch (estado) {
      case 'Pendiente':
        return Colors.orange;
      case 'En preparación':
        return Colors.blue;
      case 'En camino':
        return Colors.purple;
      case 'Completado':
        return Colors.green;
      case 'Cancelado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String estado) {
    switch (estado) {
      case 'Pendiente':
        return Icons.schedule;
      case 'En preparación':
        return Icons.restaurant;
      case 'En camino':
        return Icons.delivery_dining;
      case 'Completado':
        return Icons.check_circle;
      case 'Cancelado':
        return Icons.cancel;
      default:
        return Icons.shopping_bag;
    }
  }
}