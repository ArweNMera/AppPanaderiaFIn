import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shimmer/shimmer.dart';
import '../models/producto_model.dart';
import 'producto_card.dart';

class RelatedProductsList extends StatelessWidget {
  final String category;
  final String currentProductId;
  // Esta llave "falsa" es necesaria para satisfacer el constructor de ProductoCard.
  // La animación de "vuelo" no funcionará desde aquí, pero la tarjeta sí.
  final GlobalKey _fakeCartKey = GlobalKey();


  RelatedProductsList({
    super.key,
    required this.category,
    required this.currentProductId,
  });

  @override
  Widget build(BuildContext context) {
    // La consulta a Firestore
    final productsStream = FirebaseFirestore.instance
        .collection('productos')
        .where('categoria', isEqualTo: category)
        // 'isNotEqualTo' es una consulta válida para IDs de documento
        .where(FieldPath.documentId, isNotEqualTo: currentProductId)
        .limit(5) // Traemos hasta 5 productos relacionados
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: productsStream,
      builder: (context, snapshot) {
        // --- 1. Estado de Carga (Shimmer) ---
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildShimmerLoading();
        }

        // --- 2. Sin Datos o Error ---
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty || snapshot.hasError) {
          // No muestra nada si no hay relacionados (o si hay error)
          return const SizedBox.shrink(); 
        }

        // --- 3. Muestra la Lista Horizontal ---
        final relatedProducts = snapshot.data!.docs
            .map((doc) => Producto.fromFirestore(doc))
            .toList();

        return SizedBox(
          height: 250, // Altura fija para la lista horizontal
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            itemCount: relatedProducts.length,
            itemBuilder: (context, index) {
              // Damos un ancho fijo a cada tarjeta
              return SizedBox(
                width: 180, 
                child: Padding(
                  padding: const EdgeInsets.only(right: 12.0),
                  child: ProductoCard(
                    producto: relatedProducts[index],
                    cartIconKey: _fakeCartKey,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  // Widget de Shimmer para la carga de productos relacionados
  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: SizedBox(
        height: 250,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          itemCount: 3,
          itemBuilder: (context, index) {
            return SizedBox(
              width: 180,
              child: Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 120, color: Colors.white),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(height: 16, width: 100, color: Colors.white),
                            const SizedBox(height: 4),
                            Container(height: 12, width: 60, color: Colors.white),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
