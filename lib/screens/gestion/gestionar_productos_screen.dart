import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/producto_model.dart';
import 'producto_form_screen.dart';
import '../../utils/drive_helper.dart'; // <-- Importamos el conversor de Drive

class GestionarProductosScreen extends StatefulWidget {
  const GestionarProductosScreen({super.key});

  @override
  State<GestionarProductosScreen> createState() => _GestionarProductosScreenState();
}

class _GestionarProductosScreenState extends State<GestionarProductosScreen> {
  // Navega al formulario para crear un producto nuevo (null)
  void _navegarAFormulario(BuildContext context, [Producto? producto]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProductoFormScreen(producto: producto),
      ),
    );
  }

  // Muestra un diálogo de confirmación antes de eliminar
  Future<void> _confirmarEliminar(BuildContext context, String productoId) async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Estás seguro?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
            onPressed: () {
              FirebaseFirestore.instance.collection('productos').doc(productoId).delete();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestionar Productos'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('productos').orderBy('nombre').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No hay productos para gestionar.'));
          }

          final productos = snapshot.data!.docs.map((doc) => Producto.fromFirestore(doc)).toList();

          return ListView.builder(
            itemCount: productos.length,
            itemBuilder: (context, index) {
              final producto = productos[index];

              // --- LÓGICA DE IMAGEN ACTUALIZADA ---
              // 1. Obtiene la PRIMERA imagen de la nueva lista
              final String? firstImageUrl = producto.imageUrls.isNotEmpty
                  ? producto.imageUrls.first
                  : null;
              
              // 2. Convierte el enlace si es de Google Drive
              String? finalImageUrl;
              if (firstImageUrl != null && firstImageUrl.isNotEmpty) {
                if (firstImageUrl.contains('drive.google.com')) {
                  finalImageUrl = convertirEnlaceDriveADirecto(firstImageUrl);
                } else {
                  finalImageUrl = firstImageUrl;
                }
              }
              // --- FIN DE LA LÓGICA DE IMAGEN ---

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: ListTile(
                  // --- WIDGET 'leading' ACTUALIZADO ---
                  leading: (finalImageUrl != null)
                      ? Image.network(
                          finalImageUrl,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => 
                            const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                        )
                      : Container(
                          width: 50,
                          height: 50,
                          color: Colors.grey[200],
                          child: const Icon(Icons.image_not_supported, size: 40, color: Colors.grey),
                        ),
                  title: Text(producto.nombre),
                  subtitle: Text('S/ ${producto.precio.toStringAsFixed(2)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _navegarAFormulario(context, producto),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _confirmarEliminar(context, producto.id!),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      // Botón flotante para añadir nuevos productos
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navegarAFormulario(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}
