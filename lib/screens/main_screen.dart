import 'package:flutter/material.dart';
import 'package:pandelicia/providers/auth_provider.dart';
import 'package:provider/provider.dart';
// Importamos los tabs que SÍ se usarán
import 'tabs/catalogo_tab.dart';
import 'tabs/gestionar_tab.dart';
import 'tabs/perfil_tab.dart';
// Ya NO importamos cart_screen.dart, badges, o cart_provider.dart

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // --- PÁGINAS ACTUALIZADAS ---
    // Se eliminó 'const CartScreen()' de esta lista.
    final List<Widget> pages = [
      const CatalogoTab(), // El catálogo ahora contiene el ícono del carrito
      if (authProvider.isAdmin) const GestionarTab(),
      const PerfilTab(),
    ];

    // --- ÍTEMS DE NAVEGACIÓN ACTUALIZADOS ---
    final List<BottomNavigationBarItem> navItems = [
      const BottomNavigationBarItem(
        icon: Icon(Icons.store),
        label: 'Catálogo',
      ),
      // Se eliminó el BottomNavigationBarItem del carrito.
      if (authProvider.isAdmin)
        const BottomNavigationBarItem(
          icon: Icon(Icons.settings),
          label: 'Gestionar',
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.person),
        label: 'Perfil',
      ),
    ];

    // Ajuste de seguridad para el índice
    if (_selectedIndex >= pages.length) {
      _selectedIndex = 0;
    }

    return Scaffold(
      // El body se actualiza automáticamente con la página seleccionada
      body: Center(
        child: pages.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: navItems,
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed, // Asegura que todos los ítems sean visibles
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
    );
  }
}