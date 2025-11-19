import 'package:cloud_firestore/cloud_firestore.dart';

class Producto {
  final String? id;
  final String nombre;
  final String descripcion;
  final double precio;
  final List<String> imageUrls;
  final String categoria;
  final bool isNew;
  final bool isOnSale;
  final String unit; // <-- CAMPO AÑADIDO

  Producto({
    this.id,
    required this.nombre,
    required this.descripcion,
    required this.precio,
    required this.imageUrls,
    required this.categoria,
    required this.isNew,
    required this.isOnSale,
    required this.unit, // <-- CAMPO AÑADIDO
  });

  Map<String, dynamic> toFirestore() {
    return {
      'nombre': nombre,
      'descripcion': descripcion,
      'precio': precio,
      'imageUrls': imageUrls,
      'categoria': categoria,
      'isNew': isNew,
      'isOnSale': isOnSale,
      'unit': unit, // <-- CAMPO AÑADIDO
    };
  }

  factory Producto.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>?;
    
    if (data == null) throw "El documento del producto está vacío";

    List<String> images = [];
    if (data['imageUrls'] != null) {
      images = List<String>.from(data['imageUrls']);
    } else if (data['imageUrl'] != null && (data['imageUrl'] as String).isNotEmpty) {
      images = [data['imageUrl'] as String];
    }

    return Producto(
      id: doc.id,
      nombre: data['nombre'] ?? '',
      descripcion: data['descripcion'] ?? '',
      precio: (data['precio'] ?? 0.0).toDouble(),
      imageUrls: images,
      categoria: data['categoria'] ?? 'General',
      isNew: data['isNew'] ?? false,
      isOnSale: data['isOnSale'] ?? false,
      unit: data['unit'] ?? 'unidad', // <-- CAMPO AÑADIDO con valor por defecto
    );
  }
}

