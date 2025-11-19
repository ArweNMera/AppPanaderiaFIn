import 'package:flutter/widgets.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

// --- CONFIGURACIÓN DE FIREBASE ---
const firebaseOptions = FirebaseOptions(
  apiKey: "AIzaSyCLYEsOrxYNAI4olKbhldAp4YafIdn9fOI",
  appId: "1:1030135158857:android:89fff9fdb8b09054e68798",
  messagingSenderId: "1030135158857",
  projectId: "pandelicia-bc9c8",
  storageBucket: "pandelicia-bc9c8.appspot.com",
);

// --- NUEVOS PRODUCTOS PARA AGREGAR ---
final List<Map<String, String>> nuevosProductos = [
  // 🥖 PANES ARTESANALES
  {"nombre": "Pan Multigrano", "descripcion": "Rico en fibra, elaborado con semillas y granos enteros.", "categoria": "Panes"},
  {"nombre": "Pan de Queso Serrano", "descripcion": "Crujiente por fuera y relleno de queso fresco.", "categoria": "Panes"},
  {"nombre": "Pan Integral con Miel", "descripcion": "Dulce y saludable, endulzado naturalmente con miel.", "categoria": "Panes"},
  {"nombre": "Pan Chabata de Ajo", "descripcion": "Ciabatta con un toque de ajo y mantequilla.", "categoria": "Panes"},
  {"nombre": "Pan de Salvado", "descripcion": "Pan clásico alto en fibra y bajo en grasa.", "categoria": "Panes"},

  // 🍰 TORTAS
  {"nombre": "Torta de Frutas", "descripcion": "Torta esponjosa con frutas naturales y crema batida.", "categoria": "Postres"},
  {"nombre": "Torta Selva Blanca", "descripcion": "Bizcocho de vainilla, crema batida y duraznos.", "categoria": "Postres"},
  {"nombre": "Torta de Chocolate y Fresas", "descripcion": "Deliciosa mezcla de chocolate intenso con fresas frescas.", "categoria": "Postres"},
  {"nombre": "Torta Red Velvet", "descripcion": "Bizcocho rojo con cobertura de queso crema.", "categoria": "Postres"},
  {"nombre": "Torta de Maracuyá", "descripcion": "Fresca y tropical, con relleno de mousse de maracuyá.", "categoria": "Postres"},

  // 🧁 POSTRES Y DULCES
  {"nombre": "Cupcake de Chocolate", "descripcion": "Pequeño pastel individual con frosting cremoso.", "categoria": "Postres"},
  {"nombre": "Mini Tartaletas de Fruta", "descripcion": "Base de masa dulce con crema pastelera y frutas.", "categoria": "Postres"},
  {"nombre": "Brownie de Caramelo", "descripcion": "Brownie clásico con un toque de caramelo salado.", "categoria": "Postres"},

  // ☕ BEBIDAS ADICIONALES
  {"nombre": "Café Espresso Doble", "descripcion": "Café intenso y concentrado, doble carga de energía.", "categoria": "Bebidas"},
  {"nombre": "Limonada Frozen", "descripcion": "Refrescante limonada frappé ideal para el verano.", "categoria": "Bebidas"},
  {"nombre": "Té Verde con Miel y Limón", "descripcion": "Bebida saludable y revitalizante.", "categoria": "Bebidas"},

  // 🥪 SANDWICHES Y SALADOS
  {"nombre": "Sandwich de Jamón Serrano", "descripcion": "Pan artesanal con jamón serrano, queso y rúcula.", "categoria": "Especialidades"},
  {"nombre": "Panini Caprese", "descripcion": "Tomate, mozzarella y albahaca en pan focaccia.", "categoria": "Especialidades"},
  {"nombre": "Empanada de Pollo", "descripcion": "Relleno de pollo sazonado con especias suaves.", "categoria": "Especialidades"},
];

// --- SCRIPT PRINCIPAL ---
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);

  print('✅ Conectado a Firebase');
  await agregarNuevosProductos();
  print('🎉 Proceso completado.');
}

// --- AGREGA SOLO LOS NUEVOS PRODUCTOS ---
Future<void> agregarNuevosProductos() async {
  final firestore = FirebaseFirestore.instance;
  final collection = firestore.collection('productos');
  final random = Random();

  for (final productoData in nuevosProductos) {
    final nombre = productoData['nombre']!;
    final existente = await collection.where('nombre', isEqualTo: nombre).get();

    if (existente.docs.isNotEmpty) {
      print('⚠️ Ya existe "$nombre", se omite.');
      continue; // No lo duplicamos
    }

    final nuevoProducto = {
      'nombre': productoData['nombre'],
      'descripcion': productoData['descripcion'],
      'categoria': productoData['categoria'],
      'precio': double.parse((5 + random.nextDouble() * 25).toStringAsFixed(2)),
      'imageUrls': [], // Se puede rellenar después con Drive
      'unit': 'unidad',
      'isNew': random.nextDouble() > 0.8,
      'isOnSale': random.nextDouble() > 0.9,
    };

    await collection.add(nuevoProducto);
    print('✅ Producto agregado: $nombre');
  }
}
