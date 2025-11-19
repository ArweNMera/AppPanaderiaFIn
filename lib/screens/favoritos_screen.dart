import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/auth_provider.dart';
import '../models/producto_model.dart';
import '../widgets/producto_card.dart';

class FavoritosScreen extends StatelessWidget {
  const FavoritosScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Obtenemos la lista de IDs de favoritos desde AuthProvider
    final favoriteIds = Provider.of<AuthProvider>(context).favorites;
    
    // Necesitamos una GlobalKey para el carrito de la AppBar (ya que no la tenemos aquí)
    // Para la animación de "vuelo", pasaremos una llave "falsa". La animación
    // simplemente no ocurrirá en esta pantalla, pero la tarjeta funcionará.
    // O mejor, podemos deshabilitar la animación de vuelo en esta pantalla.
    // Por simplicidad, le pasamos una GlobalKey.
    final GlobalKey fakeCartKey = GlobalKey();


    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Favoritos'),
      ),
      body: favoriteIds.isEmpty
          // 1. Si no hay favoritos, muestra un mensaje
          ? const Center(
              child: Text(
                'Aún no has guardado favoritos.',
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            )
          // 2. Si hay favoritos, búscalos en Firestore
          : StreamBuilder<QuerySnapshot>(
              // Usamos 'whereIn' para buscar solo los productos en nuestra lista de IDs
              stream: FirebaseFirestore.instance
                  .collection('productos')
                  .where(FieldPath.documentId, whereIn: favoriteIds)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No se encontraron tus productos favoritos.'));
                }

                final productos = snapshot.data!.docs
                    .map((doc) => Producto.fromFirestore(doc))
                    .toList();

                // 3. Muestra los productos en el GridView que ya conocemos
                return GridView.builder(
                  padding: const EdgeInsets.all(16.0),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16.0,
                    mainAxisSpacing: 16.0,
                    childAspectRatio: 0.70,
                  ),
                  itemCount: productos.length,
                  itemBuilder: (context, index) {
                    return ProductoCard(
                      producto: productos[index],
                      cartIconKey: fakeCartKey, // Le pasamos la llave "falsa"
                    );
                  },
                );
              },
            ),
    );
  }
}
