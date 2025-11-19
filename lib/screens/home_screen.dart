import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pandelicia/providers/auth_provider.dart';
import 'tabs/catalogo_tab.dart';
import 'tabs/gestionar_tab.dart';
import 'tabs/perfil_tab.dart';
import 'tabs/users_nearby_tab.dart';
import '../utils/auth_check.dart'; // <-- Importa el "guardia" de autenticación

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  void _onItemTapped(int index) {
    // --- LÓGICA DE "MURO DE AUTENTICACIÓN" ---
    
    // El catálogo (index 0) siempre es público y cualquiera puede verlo.
    if (index == 0) {
      setState(() => _selectedIndex = index);
      _pageController.jumpToPage(index);
      return;
    }

    // Para CUALQUIER OTRA pestaña (Cerca de Ti, Gestionar, Perfil)...
    checkAuth(context, () {
      // ...esta parte solo se ejecuta si el usuario ESTÁ autenticado.
      setState(() {
        _selectedIndex = index;
      });
      _pageController.jumpToPage(index);
      
      // Actualiza la ubicación (esto es de la función de geolocalización)
      // Se asegura de que solo se ejecute si el usuario está logueado
      Provider.of<AuthProvider>(context, listen: false).updateUserLocation();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Usamos 'watch' para que el widget reaccione a cambios de login/logout
    final authProvider = context.watch<AuthProvider>();
    final bool isAdmin = authProvider.isAdmin;

    final List<Widget> tabs = [
      const CatalogoTab(),
      const UsersNearbyTab(),
      if (isAdmin) const GestionarTab(),
      const PerfilTab(),
    ];

    // --- LÓGICA DE CIERRE DE SESIÓN ---
    // Si el usuario cierra sesión (isAuthenticated se vuelve 'false')
    // Y NO está en el catálogo (index 0)...
    if (!authProvider.isAuthenticated && _selectedIndex != 0) {
      // ...fuerza a la app a volver al catálogo en el próximo frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        setState(() => _selectedIndex = 0);
        _pageController.jumpToPage(0);
      });
    }

    return Scaffold(
      // Usamos PageView para mantener el estado de cada pestaña (ej. scroll)
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(), // Deshabilita el deslizamiento
        children: tabs,
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          const BottomNavigationBarItem(
            icon: Icon(Icons.storefront),
            label: 'Catálogo',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.map_outlined),
            label: 'Cerca de Ti',
          ),
          if (isAdmin)
            const BottomNavigationBarItem(
              icon: Icon(Icons.settings),
              label: 'Gestionar',
            ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: const Color(0xFF4E342E), // El color primario de tu tema
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed, // Asegura que todos los ítems sean visibles
        onTap: _onItemTapped, // Llama a nuestra lógica de "guardia"
      ),
    );
  }
}