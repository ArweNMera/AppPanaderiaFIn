import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pandelicia/providers/cart_provider.dart';
import 'package:provider/provider.dart';
import 'package:badges/badges.dart' as badges;
import 'package:shimmer/shimmer.dart';
import '../../models/producto_model.dart';
import '../../widgets/producto_card.dart';
import '../../utils/constants.dart'; // 📍 Importar constantes
import '../cart_screen.dart';
import '../ruta_panaderia_screen.dart';

class CatalogoTab extends StatefulWidget {
  const CatalogoTab({super.key});

  @override
  State<CatalogoTab> createState() => _CatalogoTabState();
}

class _CatalogoTabState extends State<CatalogoTab> {
  String _searchQuery = '';
  String _selectedCategory = 'Todos';
  final GlobalKey _cartIconKey = GlobalKey();
  final TextEditingController _searchController = TextEditingController();
  final PageController _bannerController = PageController();
  int _currentBannerPage = 0;
  List<Producto> _products = [];
  bool _isLoading = true;
  bool _hasError = false;

  // --- CATEGORÍAS CON ÍCONOS Y COLORES
  final Map<String, Map<String, dynamic>> categories = {
    'Todos': {
      'icon': Icons.storefront,
      'color': Colors.brown,
    },
    'Panes': {
      'icon': Icons.bakery_dining_outlined,
      'color': Colors.orange,
    },
    'Postres': {
      'icon': Icons.cake_outlined,
      'color': Colors.pink,
    },
    'Bebidas': {
      'icon': Icons.coffee_outlined,
      'color': Colors.teal,
    },
    'Especialidades': {
      'icon': Icons.lunch_dining_outlined,
      'color': Colors.purple,
    },
  };

  // --- BANNERS MEJORADOS CON INFO DE HUANCAYO
  final List<Map<String, dynamic>> _banners = [
    {
      'title': '🥖 PanDelicia Huancayo',
      'subtitle': 'Plaza Constitución - Los mejores panes',
      'icon': Icons.store,
      'color': Color(0xFFFFECB3),
      'action': 'location',
    },
    {
      'title': 'Oferta del Día',
      'subtitle': '¡2x1 en Croissants!',
      'icon': Icons.local_fire_department,
      'color': Color(0xFFFFCDD2),
      'action': 'offers',
    },
    {
      'title': 'Recién Horneado',
      'subtitle': 'Pan de Masa Madre',
      'icon': Icons.bakery_dining,
      'color': Color(0xFFD7CCC8),
      'action': 'new',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _setupBannerAutoScroll();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  void _loadProducts() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('productos')
          .orderBy('nombre')
          .get();

      if (mounted) {
        setState(() {
          _products = querySnapshot.docs
              .map((e) => Producto.fromFirestore(e))
              .toList();
          _isLoading = false;
          _hasError = false;
        });
      }
    } catch (error) {
      debugPrint('❌ Error cargando productos: $error');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  void _setupBannerAutoScroll() {
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _bannerController.hasClients) {
        final nextPage = (_currentBannerPage + 1) % _banners.length;
        _bannerController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
        _setupBannerAutoScroll();
      }
    });
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value.toLowerCase());
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _onBannerPageChanged(int page) {
    setState(() => _currentBannerPage = page);
  }

  void _onBannerTapped(String action) {
    switch (action) {
      case 'location':
        // Navegar a la pantalla de ruta a la tienda
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const RutaPanaderiaScreen(),
          ),
        );
        break;
      case 'offers':
        // Filtrar por ofertas
        setState(() {
          _selectedCategory = 'Todos';
          _searchQuery = '';
        });
        // Aquí podrías filtrar por productos en oferta
        break;
      case 'new':
        // Filtrar por nuevos productos
        setState(() {
          _selectedCategory = 'Todos';
          _searchQuery = '';
        });
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildCategoryFilter(),
          Expanded(child: _buildProductContent()),
        ],
      ),
      // 📍 Floating Action Button para ver ubicación
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const RutaPanaderiaScreen(),
            ),
          );
        },
        backgroundColor: Colors.brown.shade700,
        icon: const Icon(Icons.store, color: Colors.white),
        label: const Text(
          'Ver Tienda',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // APPBAR MEJORADO
  // -------------------------------------------------------------
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '🥖 PANDELICIA',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Huancayo - Plaza Constitución',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
      backgroundColor: Colors.brown.shade700,
      foregroundColor: Colors.white,
      elevation: 2,
      actions: [
        // Botón de ubicación
        IconButton(
          icon: const Icon(Icons.location_on),
          tooltip: 'Ver ubicación',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RutaPanaderiaScreen(),
              ),
            );
          },
        ),
        // Carrito con badge
        Consumer<CartProvider>(
          builder: (_, cart, child) => badges.Badge(
            badgeContent: Text(
              cart.itemCount.toString(),
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
            showBadge: cart.itemCount > 0,
            badgeStyle: badges.BadgeStyle(
              badgeColor: Colors.red,
              padding: const EdgeInsets.all(6),
            ),
            position: badges.BadgePosition.topEnd(top: 0, end: 3),
            child: child!,
          ),
          child: IconButton(
            key: _cartIconKey,
            icon: const Icon(Icons.shopping_cart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
        ),
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          color: Colors.brown.shade700,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _buildSearchBar(),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // BARRA DE BÚSQUEDA MEJORADA
  // -------------------------------------------------------------
  Widget _buildSearchBar() {
    return TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Buscar panes, postres, bebidas...',
        hintStyle: TextStyle(fontSize: 14, color: Colors.grey[500]),
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: _clearSearch,
              )
            : null,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(25),
          borderSide: const BorderSide(color: Colors.brown, width: 2),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // FILTRO DE CATEGORÍAS MEJORADO
  // -------------------------------------------------------------
  Widget _buildCategoryFilter() {
    return Container(
      height: 65,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: categories.entries.map((entry) {
          final isSelected = entry.key == _selectedCategory;
          final categoryData = entry.value;
          
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              avatar: Icon(
                categoryData['icon'] as IconData,
                color: isSelected ? Colors.white : categoryData['color'] as Color,
                size: 20,
              ),
              label: Text(entry.key),
              selected: isSelected,
              selectedColor: Colors.brown.shade700,
              backgroundColor: Colors.grey[100],
              checkmarkColor: Colors.white,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected ? Colors.brown.shade700 : Colors.grey.shade300,
                  width: isSelected ? 2 : 1,
                ),
              ),
              onSelected: (_) => setState(() => _selectedCategory = entry.key),
            ),
          );
        }).toList(),
      ),
    );
  }

  // -------------------------------------------------------------
  // CONTENIDO PRINCIPAL
  // -------------------------------------------------------------
  Widget _buildProductContent() {
    if (_isLoading) {
      return _buildShimmerLoading();
    }

    if (_hasError) {
      return _buildErrorState();
    }

    if (_products.isEmpty) {
      return _buildEmptyState();
    }

    // FILTRO DE BÚSQUEDA
    final bySearch = _searchQuery.isEmpty
        ? _products
        : _products
            .where((p) =>
                p.nombre.toLowerCase().contains(_searchQuery) ||
                (p.descripcion?.toLowerCase().contains(_searchQuery) ?? false) ||
                p.categoria.toLowerCase().contains(_searchQuery))
            .toList();

    // FILTRO DE CATEGORÍA
    final filtered = _selectedCategory == "Todos"
        ? bySearch
        : bySearch.where((p) => p.categoria == _selectedCategory).toList();

    // SI HAY FILTRO → MOSTRAR SOLO GRID
    if (_searchQuery.isNotEmpty || _selectedCategory != "Todos") {
      if (filtered.isEmpty) {
        return _buildNoResultsState();
      }
      return _buildProductGrid(filtered);
    }

    // SIN FILTRO → MOSTRAR ESCAPARATE
    return _buildShowcase(_products);
  }

  // -------------------------------------------------------------
  // ESCAPARATE CON BANNERS Y SECCIONES
  // -------------------------------------------------------------
  Widget _buildShowcase(List<Producto> all) {
    final destacados = all.where((p) => p.isNew || p.isOnSale).toList();
    final panes = all.where((p) => p.categoria == "Panes").toList();
    final postres = all.where((p) => p.categoria == "Postres").toList();
    final bebidas = all.where((p) => p.categoria == "Bebidas").toList();

    return ListView(
      children: [
        const SizedBox(height: 12),
        _buildHeroCarousel(),

        if (destacados.isNotEmpty)
          _buildHorizontalSection("🌟 Destacados", destacados),

        if (panes.isNotEmpty)
          _buildGridSection("🥖 Panes Frescos", panes.take(6).toList()),

        if (postres.isNotEmpty)
          _buildGridSection("🍰 Postres Deliciosos", postres.take(4).toList()),

        if (bebidas.isNotEmpty)
          _buildHorizontalSection("☕ Bebidas", bebidas),

        const SizedBox(height: 80), // Espacio para el FAB
      ],
    );
  }

  // -------------------------------------------------------------
  // CARRUSEL HERO MEJORADO CON ACCIONES
  // -------------------------------------------------------------
  Widget _buildHeroCarousel() {
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _banners.length,
            onPageChanged: _onBannerPageChanged,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => _onBannerTapped(_banners[i]['action'] as String),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _banner(
                  _banners[i]['title'] as String,
                  _banners[i]['subtitle'] as String,
                  _banners[i]['icon'] as IconData,
                  _banners[i]['color'] as Color?,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildBannerIndicator(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _banner(String title, String subtitle, IconData icon, Color? color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: color ?? Colors.orange[100],
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              color ?? Colors.orange[100]!,
              Colors.white,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.brown.shade700,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'Ver más',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(icon, size: 60, color: Colors.black26),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_banners.length, (index) {
        final isActive = _currentBannerPage == index;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: isActive ? 24 : 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive ? Colors.brown.shade700 : Colors.grey.shade300,
          ),
        );
      }),
    );
  }

  // -------------------------------------------------------------
  // SECCIÓN HORIZONTAL
  // -------------------------------------------------------------
  Widget _buildHorizontalSection(String title, List<Producto> products) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        SizedBox(
          height: 260,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            itemBuilder: (_, i) => SizedBox(
              width: 180,
              child: Padding(
                padding: EdgeInsets.only(
                  right: i == products.length - 1 ? 0 : 12,
                ),
                child: ProductoCard(
                  producto: products[i],
                  cartIconKey: _cartIconKey,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // SECCIÓN EN CUADRÍCULA
  // -------------------------------------------------------------
  Widget _buildGridSection(String title, List<Producto> products) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(title),
        GridView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.70,
          ),
          itemCount: products.length,
          itemBuilder: (_, i) => ProductoCard(
            producto: products[i],
            cartIconKey: _cartIconKey,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: Colors.black87,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            height: 3,
            width: 40,
            decoration: BoxDecoration(
              color: Colors.brown.shade700,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // GRID DE PRODUCTOS (BÚSQUEDA/FILTROS)
  // -------------------------------------------------------------
  Widget _buildProductGrid(List<Producto> products) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          color: Colors.grey[50],
          child: Row(
            children: [
              Icon(Icons.filter_list, size: 18, color: Colors.grey[600]),
              const SizedBox(width: 8),
              Text(
                '${products.length} producto${products.length != 1 ? 's' : ''} encontrado${products.length != 1 ? 's' : ''}',
                style: TextStyle(
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const Spacer(),
              if (_searchQuery.isNotEmpty || _selectedCategory != "Todos")
                TextButton.icon(
                  icon: const Icon(Icons.clear, size: 16),
                  label: const Text('Limpiar'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.brown.shade700,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: () {
                    _clearSearch();
                    setState(() => _selectedCategory = 'Todos');
                  },
                ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.70,
            ),
            itemCount: products.length,
            itemBuilder: (_, i) => ProductoCard(
              producto: products[i],
              cartIconKey: _cartIconKey,
            ),
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------
  // ESTADOS MEJORADOS
  // -------------------------------------------------------------
  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 20),
          const Text(
            'No se encontraron productos',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Intenta con otros términos o categorías',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.clear_all),
            label: const Text('Limpiar filtros'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            onPressed: () {
              _clearSearch();
              setState(() => _selectedCategory = 'Todos');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 80, color: Colors.red[300]),
          const SizedBox(height: 20),
          const Text(
            'Error al cargar productos',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Verifica tu conexión a internet',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Reintentar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.brown.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            onPressed: () {
              setState(() {
                _isLoading = true;
                _hasError = false;
              });
              _loadProducts();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 20),
          const Text(
            'No hay productos disponibles',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vuelve a intentarlo más tarde',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------
  // SHIMMER LOADING
  // -------------------------------------------------------------
  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView(
        children: [
          _buildShimmerBanner(),
          _buildShimmerSection(),
          _buildShimmerSection(),
          _buildShimmerGrid(),
        ],
      ),
    );
  }

  Widget _buildShimmerBanner() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }

  Widget _buildShimmerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          child: Container(
            height: 24,
            width: 150,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        SizedBox(
          height: 260,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 4,
            itemBuilder: (_, __) => Container(
              width: 180,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildShimmerGrid() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.70,
        ),
        itemCount: 4,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
      ),
    );
  }
}