import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../models/cart_item_model.dart';
import '../utils/auth_check.dart'; // ✅ Para validar sesión
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _couponController = TextEditingController();

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Tu Carrito'),
            actions: [
              if (cart.items.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.delete_sweep),
                  onPressed: () => _mostrarDialogoVaciarCarrito(context, cart),
                ),
            ],
          ),
          body: cart.items.isEmpty
              ? const Center(
                  child: Text(
                    'Tu carrito está vacío.',
                    style: TextStyle(fontSize: 18),
                  ),
                )
              : Column(
                  children: [
                    _buildResumenPrecios(context, cart),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: cart.items.length,
                        itemBuilder: (ctx, i) {
                          final cartItem = cart.items.values.toList()[i];
                          final productId = cart.items.keys.toList()[i];
                          return _buildCartItemTile(context, cart, productId, cartItem);
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }

  /// --- ITEM DEL CARRITO ---
  Widget _buildCartItemTile(BuildContext context, CartProvider cart, String id, CartItem item) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: FittedBox(
              child: Text('S/${item.producto.precio.toStringAsFixed(2)}'),
            ),
          ),
        ),
        title: Text(item.producto.nombre),
        subtitle: Text('Subtotal: S/ ${item.subtotal.toStringAsFixed(2)}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove),
              onPressed: () => cart.decrementItemQuantity(id),
            ),
            Text('${item.quantity}x'),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => cart.incrementItemQuantity(id),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => cart.removeItem(id),
            ),
          ],
        ),
      ),
    );
  }

  /// --- SECCIÓN DE CUPÓN Y RESUMEN ---
  Widget _buildResumenPrecios(BuildContext context, CartProvider cart) {
    final bool hasCoupon = cart.appliedCoupon != null;

    return Card(
      margin: const EdgeInsets.all(12),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (!hasCoupon)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _couponController,
                      decoration: const InputDecoration(
                        labelText: 'Código de cupón',
                      ),
                      textCapitalization: TextCapitalization.characters,
                    ),
                  ),
                  const SizedBox(width: 10),
                  cart.isLoadingCoupon
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : ElevatedButton(
                          onPressed: () async {
                            final code = _couponController.text.trim();
                            if (code.isEmpty) return;

                            final error = await cart.applyCoupon(code);
                            if (error != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(error),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            } else {
                              _couponController.clear();
                            }
                          },
                          child: const Text('Aplicar'),
                        ),
                ],
              ),

            const SizedBox(height: 12),
            _buildPriceRow('Subtotal:', 'S/ ${cart.subtotal.toStringAsFixed(2)}'),

            if (hasCoupon)
              _buildPriceRow(
                'Descuento (${cart.appliedCoupon!.id}):',
                '- S/ ${cart.discount.toStringAsFixed(2)}',
                color: Colors.green,
              ),

            const Divider(height: 16, thickness: 1),
            _buildPriceRow(
              'Total:',
              'S/ ${cart.totalPrice.toStringAsFixed(2)}',
              isTotal: true,
            ),

            if (hasCoupon)
              TextButton.icon(
                icon: const Icon(Icons.cancel, size: 16, color: Colors.red),
                label: const Text('Quitar cupón', style: TextStyle(color: Colors.red)),
                onPressed: cart.removeCoupon,
              ),

            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('FINALIZAR COMPRA', style: TextStyle(fontSize: 16)),
                onPressed: () {
                  // ✅ Protección con checkAuth
                  checkAuth(context, () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const CheckoutScreen()),
                    );
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// --- FILA DE PRECIOS ---
  Widget _buildPriceRow(String title, String amount, {bool isTotal = false, Color? color}) {
    final style = TextStyle(
      fontSize: isTotal ? 20 : 16,
      fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
      color: color,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: style),
          Text(amount, style: style),
        ],
      ),
    );
  }

  /// --- DIÁLOGO PARA VACIAR CARRITO ---
  void _mostrarDialogoVaciarCarrito(BuildContext context, CartProvider cart) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Vaciar carrito?'),
        content: const Text('¿Deseas eliminar todos los productos del carrito?'),
        actions: [
          TextButton(
            child: const Text('Cancelar'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TextButton(
            child: const Text('Sí, vaciar'),
            onPressed: () {
              cart.clearCart();
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }
}
