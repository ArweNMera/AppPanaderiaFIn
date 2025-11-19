import 'package:flutter/material.dart';
import 'package:pandelicia/models/producto_model.dart';
import 'package:pandelicia/providers/auth_provider.dart';
import 'package:pandelicia/providers/cart_provider.dart';
import 'package:pandelicia/screens/producto_detail_screen.dart';
import 'package:provider/provider.dart';
import '../utils/auth_check.dart';
import '../utils/drive_helper.dart';

class ProductoCard extends StatefulWidget {
  final Producto producto;
  final GlobalKey cartIconKey;

  const ProductoCard({
    super.key,
    required this.producto,
    required this.cartIconKey,
  });

  @override
  State<ProductoCard> createState() => _ProductoCardState();
}

class _ProductoCardState extends State<ProductoCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bumpController;
  late final Animation<double> _bumpAnimation;
  bool _isAdded = false;
  bool _showMiniCart = false;

  @override
  void initState() {
    super.initState();
    _bumpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _bumpAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _bumpController, curve: Curves.easeOut),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _bumpController.reverse();
      });
  }

  @override
  void dispose() {
    _bumpController.dispose();
    super.dispose();
  }

  // ================================================================
  // AGREGAR AL CARRITO
  // ================================================================
  void _onAddToCart(GlobalKey iconKey) {
    final cart = Provider.of<CartProvider>(context, listen: false);
    cart.addItem(widget.producto);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${widget.producto.nombre} agregado al carrito.'),
          duration: const Duration(seconds: 2),
        ),
      );

    _startFlyingCartAnimation(iconKey);

    if (_isAdded) {
      _bumpController.forward();
      setState(() => _showMiniCart = true);

      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) setState(() => _showMiniCart = false);
      });
    } else {
      setState(() => _isAdded = true);
      Future.delayed(const Duration(milliseconds: 1300), () {
        if (mounted) setState(() => _isAdded = false);
      });
    }
  }

  // ================================================================
  // ANIMACIÓN DEL ICONO VOLANDO AL CARRITO
  // ================================================================
  void _startFlyingCartAnimation(GlobalKey iconKey) {
    final overlay = Overlay.of(context);

    final startBox = iconKey.currentContext?.findRenderObject() as RenderBox?;
    final endBox =
        widget.cartIconKey.currentContext?.findRenderObject() as RenderBox?;

    if (startBox == null || endBox == null) return;

    final start = startBox.localToGlobal(Offset.zero);
    final end = endBox.localToGlobal(Offset.zero);

    final entry = OverlayEntry(
      builder: (_) => _FlyingCart(start: start, end: end),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(milliseconds: 800), () => entry.remove());
  }

  // ================================================================
  // BADGES (OFERTA / NUEVO)
  // ================================================================
  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ================================================================
  // WIDGET PRINCIPAL - CORREGIDO SIN EXPANDED PROBLEMÁTICO
  // ================================================================
  @override
  Widget build(BuildContext context) {
    final p = widget.producto;

    // Imagen
    final String? firstUrl =
        p.imageUrls.isNotEmpty ? p.imageUrls.first : null;

    final String? imageUrl = (firstUrl != null && firstUrl.isNotEmpty)
        ? (firstUrl.contains("drive.google.com")
            ? convertirEnlaceDriveADirecto(firstUrl)
            : firstUrl)
        : null;

    final String heroTag = p.id ?? p.nombre;
    final iconKey = GlobalKey();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProductoDetailScreen(producto: p)),
        );
      },
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          // ALTURA FIJA PARA EVITAR PROBLEMAS CON GRIDVIEW
          height: 220, // Ajusta esta altura según necesites
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ============================================================
              // 1. IMAGEN (Altura fija)
              // ============================================================
              SizedBox(
                height: 130,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: heroTag,
                      child: imageUrl != null
                          ? Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _fallbackImage(),
                            )
                          : _fallbackImage(),
                    ),

                    // BADGES
                    Positioned(
                      top: 8,
                      left: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (p.isOnSale) _buildBadge("OFERTA", Colors.redAccent),
                          if (p.isNew) ...[
                            if (p.isOnSale) const SizedBox(height: 4),
                            _buildBadge("NUEVO", Colors.blueAccent),
                          ],
                        ],
                      ),
                    ),

                    // FAVORITOS
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Consumer<AuthProvider>(
                        builder: (context, auth, child) {
                          final bool isFav =
                              p.id != null ? auth.isFavorite(p.id!) : false;
                          return IconButton(
                            icon: Icon(
                              isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav ? Colors.red : Colors.white,
                            ),
                            onPressed: () {
                              checkAuth(context, () {
                                if (p.id != null) auth.toggleFavorite(p.id!);
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // ============================================================
              // 2. CONTENIDO (SIN EXPANDED - usando altura fija o Flexible)
              // ============================================================
              Expanded( // ✅ Este Expanded SÍ funciona porque está dentro de un Container con altura fija
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // NOMBRE Y CATEGORÍA
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // NOMBRE
                          Text(
                            p.nombre,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          // CATEGORÍA
                          Text(
                            p.categoria,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),

                      // PRECIO Y BOTÓN
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // PRECIO
                          Flexible(
                            child: Text(
                              "S/ ${p.precio.toStringAsFixed(2)} / ${p.unit}",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: Color(0xFF2E2A26),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // BOTÓN DE CARRITO
                          ScaleTransition(
                            scale: _bumpAnimation,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                InkWell(
                                  key: iconKey,
                                  onTap: () => _onAddToCart(iconKey),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(milliseconds: 250),
                                      child: Icon(
                                        _isAdded
                                            ? Icons.check
                                            : Icons.add_shopping_cart,
                                        key: ValueKey(_isAdded),
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),

                                // Mini carrito saliendo
                                if (_showMiniCart)
                                  Positioned(
                                    right: -5,
                                    top: -8,
                                    child: AnimatedOpacity(
                                      opacity: _showMiniCart ? 1 : 0,
                                      duration: const Duration(milliseconds: 400),
                                      child: Transform.scale(
                                        scale: 0.6,
                                        child: Icon(
                                          Icons.add_shopping_cart,
                                          color: Theme.of(context)
                                              .primaryColor
                                              .withOpacity(0.8),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fallbackImage() {
    return Container(
      color: Colors.grey[100],
      child: const Icon(
        Icons.bakery_dining_outlined,
        size: 40,
        color: Colors.grey,
      ),
    );
  }
}

// ================================================================
// ANIMACIÓN DEL CARRITO VOLADOR
// ================================================================
class _FlyingCart extends StatefulWidget {
  final Offset start;
  final Offset end;

  const _FlyingCart({required this.start, required this.end});

  @override
  State<_FlyingCart> createState() => _FlyingCartState();
}

class _FlyingCartState extends State<_FlyingCart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _pos;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    final curve =
        CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic);

    _pos = Tween<Offset>(begin: widget.start, end: widget.end).animate(curve);

    _opacity = TweenSequence([
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 75),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 25),
    ]).animate(_controller);

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(_) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        return Positioned(
          top: _pos.value.dy,
          left: _pos.value.dx,
          child: Opacity(
            opacity: _opacity.value,
            child: const Icon(
              Icons.shopping_cart,
              size: 26,
              color: Colors.orangeAccent,
            ),
          ),
        );
      },
    );
  }
}