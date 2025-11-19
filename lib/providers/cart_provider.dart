import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/producto_model.dart';
import '../models/cart_item_model.dart';
import '../models/coupon_model.dart';

class CartProvider with ChangeNotifier {
  final Map<String, CartItem> _items = {};

  // --- LÓGICA DE CUPONES ---
  Coupon? _appliedCoupon;
  double _discount = 0.0;
  bool _isLoadingCoupon = false;

  Map<String, CartItem> get items => {..._items};
  int get itemCount => _items.length;
  Coupon? get appliedCoupon => _appliedCoupon;
  double get discount => _discount;
  bool get isLoadingCoupon => _isLoadingCoupon;

  // Calcula el subtotal (precio ANTES del descuento)
  double get subtotal {
    var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.subtotal;
    });
    return total;
  }

  // Calcula el total FINAL (precio DESPUÉS del descuento)
  double get totalPrice {
    return subtotal - _discount;
  }

  // --- NUEVA FUNCIÓN: APLICAR CUPÓN ---
  Future<String?> applyCoupon(String code) async {
    _isLoadingCoupon = true;
    notifyListeners();

    try {
      final doc = await FirebaseFirestore.instance.collection('cupones').doc(code).get();

      if (!doc.exists) {
        throw 'El cupón no existe.';
      }

      final coupon = Coupon.fromFirestore(doc);

      if (!coupon.activo) {
        throw 'El cupón ha expirado o no es válido.';
      }

      // Cálculo del descuento
      if (coupon.tipo == 'porcentaje') {
        _discount = subtotal * (coupon.valor / 100);
      } else {
        _discount = coupon.valor;
        // No dejes que el descuento sea mayor que el subtotal
        if (_discount > subtotal) {
          _discount = subtotal;
        }
      }

      _appliedCoupon = coupon;
      return null; // Éxito

    } catch (e) {
      _discount = 0.0;
      _appliedCoupon = null;
      return e.toString(); // Devuelve el mensaje de error
    } finally {
      _isLoadingCoupon = false;
      notifyListeners();
    }
  }

  // --- NUEVA FUNCIÓN: QUITAR CUPÓN ---
  void removeCoupon() {
    _appliedCoupon = null;
    _discount = 0.0;
    notifyListeners();
  }

  void addItem(Producto producto) {
    if (producto.id == null) return;
    if (_items.containsKey(producto.id)) {
      _items.update(
        producto.id!,
        (existingCartItem) => CartItem(
          producto: existingCartItem.producto,
          quantity: existingCartItem.quantity + 1,
        ),
      );
    } else {
      _items.putIfAbsent(
        producto.id!,
        () => CartItem(producto: producto),
      );
    }
    _recalculateDiscount(); // Recalcula el descuento si el carrito cambia
    notifyListeners();
  }

  void incrementItemQuantity(String productoId) {
    if (_items.containsKey(productoId)) {
      _items.update(productoId, (item) => CartItem(producto: item.producto, quantity: item.quantity + 1));
      _recalculateDiscount();
      notifyListeners();
    }
  }

  void decrementItemQuantity(String productoId) {
    if (!_items.containsKey(productoId)) return;
    if (_items[productoId]!.quantity > 1) {
       _items.update(productoId, (item) => CartItem(producto: item.producto, quantity: item.quantity - 1));
    } else {
      _items.remove(productoId);
    }
    _recalculateDiscount();
    notifyListeners();
  }

  void removeItem(String productId) {
    _items.remove(productId);
    _recalculateDiscount();
    notifyListeners();
  }

  void clearCart() {
    _items.clear();
    _recalculateDiscount();
    notifyListeners();
  }

  // Función privada para recalcular el descuento si se cambia el carrito
  void _recalculateDiscount() {
    if (_appliedCoupon == null) {
      _discount = 0.0;
      return;
    }
    
    if (_appliedCoupon!.tipo == 'porcentaje') {
      _discount = subtotal * (_appliedCoupon!.valor / 100);
    } else {
      _discount = _appliedCoupon!.valor;
      if (_discount > subtotal) {
        _discount = subtotal;
      }
    }
  }
}
