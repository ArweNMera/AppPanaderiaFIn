import 'package:pandelicia/models/producto_model.dart';

// Este modelo representa un ítem dentro del carrito de compras.
class CartItem {
  final Producto producto;
  int quantity;

  CartItem({
    required this.producto,
    this.quantity = 1,
  });

  // Calcula el subtotal para este ítem.
  double get subtotal => producto.precio * quantity;
}
