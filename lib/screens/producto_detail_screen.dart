import 'package:flutter/material.dart';
import 'package:pandelicia/models/producto_model.dart';
import 'package:pandelicia/providers/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:intl/intl.dart';
import '../models/review_model.dart';
import '../providers/cart_provider.dart';
import '../utils/drive_helper.dart';
import 'add_review_screen.dart';
import '../widgets/related_products_list.dart';
import '../utils/auth_check.dart';

class ProductoDetailScreen extends StatefulWidget {
  final Producto producto;
  const ProductoDetailScreen({super.key, required this.producto});

  @override
  State<ProductoDetailScreen> createState() => _ProductoDetailScreenState();
}

class _ProductoDetailScreenState extends State<ProductoDetailScreen> {
  int _currentPage = 0;
  final PageController _pageController = PageController();
  final ValueNotifier<bool> _isFavoriteNotifier = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _initializeFavoriteStatus();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _isFavoriteNotifier.dispose();
    super.dispose();
  }

  void _initializeFavoriteStatus() {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (widget.producto.id != null) {
      _isFavoriteNotifier.value = auth.isFavorite(widget.producto.id!);
    }
  }

  void _onAddToCart(BuildContext context) {
    final cart = Provider.of<CartProvider>(context, listen: false);
    final producto = widget.producto;
    
    cart.addItem(producto);
    
    // Mostrar snackbar con mejor diseño
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green.shade100),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '${producto.nombre} agregado al carrito',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF2E2A26),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        action: SnackBarAction(
          label: 'VER CARRITO',
          textColor: Theme.of(context).colorScheme.secondary,
          onPressed: () {
            // Navegar al carrito si es necesario
          },
        ),
      ),
    );
  }

  void _onToggleFavorite(BuildContext context) {
    checkAuth(context, () {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (widget.producto.id != null) {
        auth.toggleFavorite(widget.producto.id!);
        _isFavoriteNotifier.value = auth.isFavorite(widget.producto.id!);
      }
    });
  }

  void _onWriteReview(BuildContext context, String productId) {
    checkAuth(context, () {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => AddReviewScreen(productId: productId),
        ),
      );
    });
  }

  Widget _buildImageSection(Producto producto) {
    final imageUrls = producto.imageUrls;
    final hasImages = imageUrls.isNotEmpty;
    final imageCount = hasImages ? imageUrls.length : 1;

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        SizedBox(
          height: 300,
          child: Hero(
            tag: producto.id ?? producto.nombre,
            child: PageView.builder(
              controller: _pageController,
              itemCount: imageCount,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                if (!hasImages) {
                  return _buildPlaceholderImage();
                }

                final imageUrl = imageUrls[index];
                final finalImageUrl = imageUrl.contains('drive.google.com') 
                    ? convertirEnlaceDriveADirecto(imageUrl) 
                    : imageUrl;

                return _buildNetworkImage(finalImageUrl);
              },
            ),
          ),
        ),
        if (imageCount > 1) _buildPageIndicator(imageCount),
      ],
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: const Color(0xFFF4F1ED),
      child: const Icon(
        Icons.bakery_dining_outlined, 
        size: 100, 
        color: Colors.grey
      ),
    );
  }

  Widget _buildNetworkImage(String imageUrl) {
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Container(
          color: const Color(0xFFF4F1ED),
          child: Center(
            child: CircularProgressIndicator(
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / 
                    loadingProgress.expectedTotalBytes!
                  : null,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: const Color(0xFFF4F1ED),
          child: const Icon(Icons.broken_image, size: 100, color: Colors.grey),
        );
      },
    );
  }

  Widget _buildPageIndicator(int pageCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(pageCount, (index) {
          return Container(
            width: 6.0,
            height: 6.0,
            margin: const EdgeInsets.symmetric(horizontal: 3.0),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _currentPage == index ? Colors.white : Colors.white.withOpacity(0.4),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildProductHeader(Producto producto) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          producto.nombre,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
        const SizedBox(height: 8),
        Chip(
          label: Text(
            producto.categoria,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Theme.of(context).primaryColor.withOpacity(0.1),
        ),
      ],
    );
  }

  Widget _buildPriceAndAddButton(Producto producto) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey.shade300),
          bottom: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'S/ ${producto.precio.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E2A26),
                  ),
                ),
                Text(
                  'por ${producto.unit}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.add_shopping_cart, size: 20),
            label: const Text(
              'AGREGAR',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E2A26),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => _onAddToCart(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(Producto producto) {
    if (producto.descripcion.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        const Text(
          'Descripción',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Text(
          producto.descripcion,
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildReviewsSection(BuildContext context, String productId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('productId', isEqualTo: productId)
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _LoadingReviews();
        }

        if (snapshot.hasError) {
          return _buildErrorState('Error al cargar reseñas');
        }

        final reviews = snapshot.data?.docs
                .map((doc) => Review.fromFirestore(doc))
                .toList() ??
            [];

        if (reviews.isEmpty) {
          return _buildEmptyReviews(productId);
        }

        return _buildReviewsContent(reviews, productId);
      },
    );
  }

  Widget _buildLoadingReviews() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(Icons.error_outline, color: Colors.red.shade400, size: 48),
            const SizedBox(height: 12),
            Text(
              message,
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyReviews(String productId) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Icon(Icons.reviews_outlined, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          const Text(
            'Este producto aún no tiene reseñas',
            style: TextStyle(fontSize: 16, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            icon: const Icon(Icons.edit),
            label: const Text('Sé el primero en opinar'),
            onPressed: () => _onWriteReview(context, productId),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewsContent(List<Review> reviews, String productId) {
    final avgRating = reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildRatingHeader(avgRating, reviews.length),
          const SizedBox(height: 16),
          _buildWriteReviewButton(productId),
          const SizedBox(height: 24),
          _buildReviewsList(reviews),
        ],
      ),
    );
  }

  Widget _buildRatingHeader(double avgRating, int reviewCount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          avgRating.toStringAsFixed(1),
          style: const TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2E2A26),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RatingBar.builder(
                initialRating: avgRating,
                minRating: 1,
                direction: Axis.horizontal,
                allowHalfRating: true,
                itemCount: 5,
                itemSize: 20.0,
                ignoreGestures: true,
                itemPadding: const EdgeInsets.symmetric(horizontal: 1.0),
                itemBuilder: (context, _) => const Icon(Icons.star, color: Colors.amber),
                onRatingUpdate: (rating) {},
              ),
              const SizedBox(height: 4),
              Text(
                'Basado en $reviewCount reseña${reviewCount != 1 ? 's' : ''}',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWriteReviewButton(String productId) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: const Icon(Icons.edit_note),
        label: const Text('Escribe tu opinión'),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
        onPressed: () => _onWriteReview(context, productId),
      ),
    );
  }

  Widget _buildReviewsList(List<Review> reviews) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: reviews.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final review = reviews[index];
        return _buildReviewCard(review);
      },
    );
  }

  Widget _buildReviewCard(Review review) {
    return Card(
      elevation: 1,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RatingBar.builder(
              initialRating: review.rating,
              itemCount: 5,
              itemSize: 16.0,
              ignoreGestures: true,
              itemPadding: const EdgeInsets.symmetric(horizontal: 1.0),
              itemBuilder: (context, _) => const Icon(Icons.star, color: Colors.amber),
              onRatingUpdate: (rating) {},
            ),
            const SizedBox(height: 12),
            if (review.comment.isNotEmpty)
              Text(
                review.comment,
                style: const TextStyle(fontSize: 15, height: 1.4),
              ),
            const SizedBox(height: 12),
            Text(
              'Por ${_formatUserEmail(review.userEmail)} • ${_formatDate(review.timestamp.toDate())}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  String _formatUserEmail(String email) {
    return email.split('@')[0];
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final producto = widget.producto;

    return Scaffold(
      appBar: AppBar(
        title: Text(producto.nombre),
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: _isFavoriteNotifier,
            builder: (context, isFav, child) {
              return IconButton(
                icon: Icon(
                  isFav ? Icons.favorite : Icons.favorite_border,
                  color: isFav ? Colors.red : null,
                ),
                onPressed: () => _onToggleFavorite(context),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sección de imágenes
            _buildImageSection(producto),

            // Detalles del producto
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProductHeader(producto),
                  const SizedBox(height: 16),
                  _buildPriceAndAddButton(producto),
                  _buildDescriptionSection(producto),
                ],
              ),
            ),

            // Reseñas
            const Divider(thickness: 8.0, height: 32.0),
            _buildSectionTitle('Calificaciones y Reseñas'),
            if (producto.id != null) _buildReviewsSection(context, producto.id!),

            // Productos relacionados
            const Divider(thickness: 8.0, height: 32.0),
            _buildSectionTitle('También te podría interesar'),
            const SizedBox(height: 16),
            if (producto.id != null)
              RelatedProductsList(
                category: producto.categoria,
                currentProductId: producto.id!,
              ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _LoadingReviews extends StatelessWidget {
  const _LoadingReviews();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24.0),
        child: CircularProgressIndicator(),
      ),
    );
  }
}