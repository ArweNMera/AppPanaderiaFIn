import 'package:flutter/widgets.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';

// --- CONFIGURACIÓN DE FIREBASE (Usa tus credenciales) ---
// (Esto está bien, usa las mismas credenciales que tu app)
const firebaseOptions = FirebaseOptions(
  apiKey: "AIzaSyCLYEsOrxYNAI4olKbhldAp4YafIdn9fOI",
  appId: "1:1030135158857:android:89fff9fdb8b09054e68798",
  messagingSenderId: "1030135158857",
  projectId: "pandelicia-bc9c8",
  storageBucket: "pandelicia-bc9c8.appspot.com",
);

// --- LISTA CON 80 PRODUCTOS Y CATEGORÍAS ---
final List<Map<String, String>> productosDeEjemplo = [
  // Panes (25)
  {"nombre": "Pan de Campaña", "descripcion": "Clásico pan de masa madre con corteza crujiente.", "categoria": "Panes"},
  {"nombre": "Baguette Parisina", "descripcion": "Larga y delgada, ideal para bocadillos.", "categoria": "Panes"},
  {"nombre": "Pan de Centeno", "descripcion": "Sabor intenso y profundo, rico en fibra.", "categoria": "Panes"},
  {"nombre": "Focaccia de Romero y Sal Gruesa", "descripcion": "Pan plano italiano con aceite de oliva.", "categoria": "Panes"},
  {"nombre": "Pan de Molde Integral", "descripcion": "Suave y nutritivo para sándwiches.", "categoria": "Panes"},
  {"nombre": "Chabata (Ciabatta)", "descripcion": "Corteza rústica y miga muy alveolada.", "categoria": "Panes"},
  {"nombre": "Pan de Maíz (Broa)", "descripcion": "Denso y ligeramente dulce, tradicionalmente rústico.", "categoria": "Panes"},
  {"nombre": "Pan de Ajo y Hierbas Finas", "descripcion": "Suave y aromático, perfecto para pastas.", "categoria": "Panes"},
  {"nombre": "Pan de Hamburguesa Brioche", "descripcion": "Suave y mantecoso para tus mejores hamburguesas.", "categoria": "Panes"},
  {"nombre": "Pretzel Salado Clásico", "descripcion": "El snack perfecto con su forma y cristales de sal.", "categoria": "Panes"},
  {"nombre": "Pan de Aceitunas Kalamata", "descripcion": "Miga suave salpicada de aceitunas negras.", "categoria": "Panes"},
  {"nombre": "Pan Siciliano con Sésamo", "descripcion": "Cubierto de semillas de sésamo, miga dorada.", "categoria": "Panes"},
  {"nombre": "Bagel Multisemillas", "descripcion": "Denso y masticable, perfecto para tostar.", "categoria": "Panes"},
  {"nombre": "Pan de Patata", "descripcion": "Increíblemente suave y tierno por el puré de patata.", "categoria": "Panes"},
  {"nombre": "Pan Pita Integral", "descripcion": "Pan plano y hueco, ideal para rellenar.", "categoria": "Panes"},
  {"nombre": "Gressini (Palitos de Pan)", "descripcion": "Finos y crujientes, perfectos como aperitivo.", "categoria": "Panes"},
  {"nombre": "Pan de Nuez y Pasas", "descripcion": "Combinación clásica ideal con quesos.", "categoria": "Panes"},
  {"nombre": "Pan de Cerveza Negra", "descripcion": "Fácil de hacer, con un sabor profundo y malteado.", "categoria": "Panes"},
  {"nombre": "Chapla Arequipeña", "descripcion": "Pan tradicional peruano, plano y crujiente.", "categoria": "Panes"},
  {"nombre": "Pan Francés Tradicional", "descripcion": "Pan de batalla, ideal para el día a día.", "categoria": "Panes"},
  {"nombre": "Pan de Yema Huancaíno", "descripcion": "Dulce y suave, un clásico de la panadería peruana.", "categoria": "Panes"},
  {"nombre": "Pan de Trigo Sarraceno (Sin Gluten)", "descripcion": "Opción sin gluten con un sabor a nuez.", "categoria": "Panes"},
  {"nombre": "Pan Árabe", "descripcion": "Fino y versátil, similar al pan de pita.", "categoria": "Panes"},
  {"nombre": "Pan de Anís", "descripcion": "Con el inconfundible aroma y sabor del anís.", "categoria": "Panes"},
  {"nombre": "Pan de Camote", "descripcion": "Pan dulce y suave con puré de camote.", "categoria": "Panes"},
  
  // Postres (35)
  {"nombre": "Croissant de Mantequilla", "descripcion": "Hojaldrado y ligero, perfecto para el desayuno.", "categoria": "Postres"},
  {"nombre": "Pain au Chocolat", "descripcion": "Delicioso hojaldre relleno de chocolate negro.", "categoria": "Postres"},
  {"nombre": "Rosca de Reyes", "descripcion": "Pan dulce decorado con frutas confitadas.", "categoria": "Postres"},
  {"nombre": "Muffin de Arándanos", "descripcion": "Tierno y jugoso, cargado de arándanos frescos.", "categoria": "Postres"},
  {"nombre": "Dona Glaseada Clásica", "descripcion": "El clásico anillo de masa frita con glaseado.", "categoria": "Postres"},
  {"nombre": "Galleta con Chips de Chocolate", "descripcion": "Crujiente por fuera, tierna por dentro.", "categoria": "Postres"},
  {"nombre": "Pan de Plátano con Nueces", "descripcion": "Húmedo y dulce, para usar plátanos maduros.", "categoria": "Postres"},
  {"nombre": "Stollen Navideño Alemán", "descripcion": "Pan con frutas confitadas, frutos secos y mazapán.", "categoria": "Postres"},
  {"nombre": "Pan de Calabaza Especiado", "descripcion": "Esponjoso y con el sabor del otoño.", "categoria": "Postres"},
  {"nombre": "Torta de Zanahoria con Frosting", "descripcion": "Pastel húmedo con glaseado de queso crema.", "categoria": "Postres"},
  {"nombre": "Ensaimada Mallorquina", "descripcion": "Dulce espiral de masa hojaldrada.", "categoria": "Postres"},
  {"nombre": "Cinnamon Roll (Rollo de Canela)", "descripcion": "Rollo de masa dulce con canela y glaseado.", "categoria": "Postres"},
  {"nombre": "Madeleines Francesas", "descripcion": "Pequeños bizcochos con forma de concha.", "categoria": "Postres"},
  {"nombre": "Bizcocho de Limón y Amapola", "descripcion": "Refrescante y aromático, con glaseado de limón.", "categoria": "Postres"},
  {"nombre": "Panettone Clásico Italiano", "descripcion": "Pan dulce de Navidad, con frutas y pasas.", "categoria": "Postres"},
  {"nombre": "Torta de Chocolate Intenso", "descripcion": "Intensa y húmeda, para amantes del chocolate.", "categoria": "Postres"},
  {"nombre": "Keke de Vainilla Casero", "descripcion": "El bizcocho por excelencia, simple y delicioso.", "categoria": "Postres"},
  {"nombre": "Alfajor de Maicena", "descripcion": "Dos galletas suaves unidas por manjar blanco.", "categoria": "Postres"},
  {"nombre": "Pionono (Brazo de Gitano)", "descripcion": "Rollo de bizcocho relleno de manjar blanco.", "categoria": "Postres"},
  {"nombre": "Cheesecake de Fresa", "descripcion": "Cremoso pastel de queso con mermelada de fresa.", "categoria": "Postres"},
  {"nombre": "Strudel de Manzana Vienés", "descripcion": "Pastel de hojaldre relleno de manzana y canela.", "categoria": "Postres"},
  {"nombre": "Brownie de Chocolate y Nueces", "descripcion": "Denso, chocolatoso y con capa crujiente.", "categoria": "Postres"},
  {"nombre": "Tostada Francesa Brioche", "descripcion": "Rebanadas de brioche doradas, un lujo.", "categoria": "Postres"},
  {"nombre": "Milhojas de Crema Pastelera", "descripcion": "Capas de hojaldre crujiente y crema suave.", "categoria": "Postres"},
  {"nombre": "Tarta de Santiago", "descripcion": "Pastel de almendras gallego, sin harina.", "categoria": "Postres"},
  {"nombre": "Macarons Parisinos (Surtido)", "descripcion": "Finas galletas de merengue de almendras.", "categoria": "Postres"},
  {"nombre": "Éclair de Chocolate", "descripcion": "Pastelito de masa choux relleno de crema.", "categoria": "Postres"},
  {"nombre": "Pastel de Tres Leches", "descripcion": "Bizcocho bañado en una mezcla de tres leches.", "categoria": "Postres"},
  {"nombre": "Crema Volteada", "descripcion": "Postre clásico peruano, suave y acaramelado.", "categoria": "Postres"},
  {"nombre": "Suspiro a la Limeña", "descripcion": "Dulce de manjar blanco cubierto con merengue.", "categoria": "Postres"},
  {"nombre": "Picarones con Miel de Chancaca", "descripcion": "Anillos fritos de zapallo y camote.", "categoria": "Postres"},
  {"nombre": "Tiramisú Italiano", "descripcion": "Capas de bizcocho, café, mascarpone y cacao.", "categoria": "Postres"},
  {"nombre": "Mousse de Maracuyá", "descripcion": "Postre aireado y tropical con fruta de la pasión.", "categoria": "Postres"},
  {"nombre": "Selva Negra", "descripcion": "Torta de chocolate, crema y cerezas.", "categoria": "Postres"},
  {"nombre": "Pie de Limón con Merengue", "descripcion": "Base de galleta, relleno de limón y merengue.", "categoria": "Postres"},
  
  // Especialidades (10)
  {"nombre": "Empanada de Carne Jugosa", "descripcion": "Deliciosa masa rellena de un guiso de carne.", "categoria": "Especialidades"},
  {"nombre": "Quiche Lorraine", "descripcion": "Tarta salada francesa con huevo, crema y tocino.", "categoria": "Especialidades"},
  {"nombre": "Sandwich de Pavo y Palta", "descripcion": "En pan ciabatta artesanal con mayonesa casera.", "categoria": "Especialidades"},
  {"nombre": "Croque Monsieur", "descripcion": "Sándwich de jamón y queso gratinado al horno.", "categoria": "Especialidades"},
  {"nombre": "Lasaña Boloñesa Individual", "descripcion": "Porción personal de la clásica lasaña italiana.", "categoria": "Especialidades"},
  {"nombre": "Humita Salada en Panca", "descripcion": "Masa de choclo tierno con queso, cocida en hoja.", "categoria": "Especialidades"},
  {"nombre": "Tamal Criollo de Cerdo", "descripcion": "Masa de maíz rellena de cerdo y ají.", "categoria": "Especialidades"},
  {"nombre": "Enrollado de Hot Dog", "descripcion": "Masa de hojaldre envuelta en una salchicha.", "categoria": "Especialidades"},
  {"nombre": "Pizza Personal a la Piedra", "descripcion": "Margarita, Pepperoni o Hawaiana.", "categoria": "Especialidades"},
  {"nombre": "Calzone de Jamón y Queso", "descripcion": "Pizza cerrada y horneada.", "categoria": "Especialidades"},
  
  // Bebidas (10)
  {"nombre": "Café Americano", "descripcion": "Espresso rebajado con agua caliente.", "categoria": "Bebidas"},
  {"nombre": "Cappuccino Italiano", "descripcion": "Espresso, leche vaporizada y espuma de leche.", "categoria": "Bebidas"},
  {"nombre": "Latte Macchiato", "descripcion": "Leche manchada con un shot de espresso.", "categoria": "Bebidas"},
  {"nombre": "Chocolate Caliente de la Casa", "descripcion": "Elaborado con chocolate belga y leche entera.", "categoria": "Bebidas"},
  {"nombre": "Jugo de Naranja Fresco", "descripcion": "Exprimido al momento, 100% natural.", "categoria": "Bebidas"},
  {"nombre": "Limonada con Hierbabuena", "descripcion": "Refrescante y perfecta para cualquier momento.", "categoria": "Bebidas"},
  {"nombre": "Té de Jazmín", "descripcion": "Té verde con el delicado aroma de flores de jazmín.", "categoria": "Bebidas"},
  {"nombre": "Infusión de Frutos Rojos", "descripcion": "Mezcla de hibisco, fresa, frambuesa y mora.", "categoria": "Bebidas"},
  {"nombre": "Frappuccino de Caramelo", "descripcion": "Bebida fría de café, leche, hielo y caramelo.", "categoria": "Bebidas"},
  {"nombre": "Agua Mineral sin Gas", "descripcion": "Botella de 500ml.", "categoria": "Bebidas"},
];

// --- FUNCIÓN PRINCIPAL DEL SCRIPT ---
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: firebaseOptions);
  
  print('Conectado a Firebase. Procediendo a poblar la base de datos...');
  
  await poblarFirestore();
  
  print('¡Proceso completado! Se han agregado ${productosDeEjemplo.length} productos a Firestore.');
}

// --- LÓGICA PARA AGREGAR LOS DATOS (CORREGIDA) ---
Future<void> poblarFirestore() async {
  final firestore = FirebaseFirestore.instance;
  final collection = firestore.collection('productos');
  final random = Random();

  for (int i = 0; i < productosDeEjemplo.length; i++) {
    final productoData = productosDeEjemplo[i];
    final precio = 5 + random.nextDouble() * 25;

    // --- MAPA DE PRODUCTO ACTUALIZADO ---
    // Este es el "plano" que coincide con tu app moderna
    final nuevoProducto = {
      'nombre': productoData['nombre'],
      'descripcion': productoData['descripcion'],
      'categoria': productoData['categoria'],
      'precio': double.parse(precio.toStringAsFixed(2)),
      
      // --- CAMPOS CORREGIDOS/AÑADIDOS ---
      'imageUrls': [], // Usa 'imageUrls' (plural, lista) en lugar de 'imageUrl' (singular, string)
      'unit': 'unidad', // Añade el campo 'unit' con un valor por defecto
      'isNew': random.nextDouble() > 0.8, // Añade 'isNew' (aprox. 20% serán "Nuevos")
      'isOnSale': random.nextDouble() > 0.9, // Añade 'isOnSale' (aprox. 10% estarán en "Oferta")
    };
    // --- FIN DEL MAPA ACTUALIZADO ---

    try {
      await collection.add(nuevoProducto);
      print('(${i + 1}/${productosDeEjemplo.length}) Producto agregado: ${nuevoProducto['nombre']}');
    } catch (e) {
      print('Error al agregar el producto ${nuevoProducto['nombre']}: $e');
    }
  }
}