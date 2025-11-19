import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart'; // Importar constantes de Huancayo
import '../favoritos_screen.dart';
import '../mis_pedidos_screen.dart';
import '../login_screen.dart';
import '../ruta_panaderia_screen.dart';

class PerfilTab extends StatefulWidget {
  const PerfilTab({super.key});

  @override
  State<PerfilTab> createState() => _PerfilTabState();
}

class _PerfilTabState extends State<PerfilTab> {
  double? _distanciaKm;
  bool _calculandoDistancia = false;

  @override
  void initState() {
    super.initState();
    _calcularDistanciaTienda();
  }

  /// Calcula la distancia desde tu ubicación a la tienda
  Future<void> _calcularDistanciaTienda() async {
    setState(() => _calculandoDistancia = true);
    
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5),
      );

      double distancia = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        kPanaderiaLat,
        kPanaderiaLng,
      ) / 1000; // Convertir a km

      if (mounted) {
        setState(() {
          _distanciaKm = distancia;
          _calculandoDistancia = false;
        });
      }
    } catch (e) {
      debugPrint('Error calculando distancia: $e');
      if (mounted) {
        setState(() => _calculandoDistancia = false);
      }
    }
  }

  /// Abre Google Maps con navegación a la tienda
  Future<void> _launchGoogleMaps() async {
    // 📍 Coordenadas actualizadas de Huancayo
    const String latitud = "$kPanaderiaLat";
    const String longitud = "$kPanaderiaLng";

    final Uri directionsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$latitud,$longitud&travelmode=driving',
    );

    try {
      if (await canLaunchUrl(directionsUrl)) {
        await launchUrl(directionsUrl, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          _showSnackBar('No se pudo abrir Google Maps', isError: true);
        }
      }
    } catch (e) {
      debugPrint('Error abriendo mapa: $e');
      if (mounted) {
        _showSnackBar('Error al abrir Google Maps', isError: true);
      }
    }
  }

  /// Abre Waze con navegación a la tienda
  Future<void> _launchWaze() async {
    final Uri wazeUrl = Uri.parse(
      'https://waze.com/ul?ll=$kPanaderiaLat,$kPanaderiaLng&navigate=yes',
    );

    try {
      if (await canLaunchUrl(wazeUrl)) {
        await launchUrl(wazeUrl, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          _showSnackBar('Waze no está instalado', isError: true);
        }
      }
    } catch (e) {
      debugPrint('Error abriendo Waze: $e');
    }
  }

  /// Copia las coordenadas al portapapeles
  Future<void> _copiarCoordenadas() async {
    const coordenadas = 'Latitud: $kPanaderiaLat, Longitud: $kPanaderiaLng';
    await Clipboard.setData(const ClipboardData(text: coordenadas));
    if (mounted) {
      _showSnackBar('📋 Coordenadas copiadas al portapapeles');
    }
  }

  /// Muestra opciones de navegación
  void _mostrarOpcionesNavegacion() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.navigation, color: Colors.brown),
                const SizedBox(width: 8),
                const Text(
                  '🥖 Cómo llegar a PanDelicia',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Huancayo - Plaza Constitución',
              style: TextStyle(color: Colors.grey[600]),
            ),
            if (_distanciaKm != null) ...[
              const SizedBox(height: 4),
              Text(
                '📏 Estás a ${_distanciaKm!.toStringAsFixed(1)} km',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
            const Divider(height: 30),
            
            // Opción 1: Ruta en la app
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE3F2FD),
                child: Icon(Icons.map, color: Colors.blue),
              ),
              title: const Text('Ver ruta en la app'),
              subtitle: const Text('Navegación integrada'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const RutaPanaderiaScreen(),
                  ),
                );
              },
            ),
            
            // Opción 2: Google Maps
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE8F5E9),
                child: Icon(Icons.directions, color: Colors.green),
              ),
              title: const Text('Abrir en Google Maps'),
              subtitle: const Text('Navegación paso a paso'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _launchGoogleMaps();
              },
            ),
            
            // Opción 3: Waze
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFFF3E0),
                child: Icon(Icons.explore, color: Colors.orange),
              ),
              title: const Text('Abrir en Waze'),
              subtitle: const Text('Navegación con alertas de tráfico'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _launchWaze();
              },
            ),
            
            // Opción 4: Copiar coordenadas
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFCE4EC),
                child: Icon(Icons.copy, color: Colors.pink),
              ),
              title: const Text('Copiar coordenadas'),
              subtitle: const Text('Lat: $kPanaderiaLat, Lng: $kPanaderiaLng'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                _copiarCoordenadas();
              },
            ),
            
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        final user = authProvider.user;

        // --- PANTALLA DE INVITADO ---
        if (user == null) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('Perfil'),
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.person_off_outlined,
                      size: 100,
                      color: Colors.grey[300],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Inicia sesión para ver tu perfil',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Guarda tus productos favoritos, mira tu historial de pedidos y más.',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        elevation: 4,
                      ),
                      icon: const Icon(Icons.login),
                      label: const Text(
                        'INICIAR SESIÓN',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 40),
                    // Acceso rápido a la tienda (sin login)
                    TextButton.icon(
                      icon: const Icon(Icons.store, color: Colors.brown),
                      label: const Text(
                        'Ver ubicación de la tienda',
                        style: TextStyle(color: Colors.brown),
                      ),
                      onPressed: _mostrarOpcionesNavegacion,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // --- PANTALLA DE USUARIO LOGUEADO ---
        return Scaffold(
          appBar: AppBar(
            title: const Text('Mi Perfil'),
            backgroundColor: Theme.of(context).primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              // Botón para actualizar distancia
              if (_distanciaKm != null)
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Actualizar distancia',
                  onPressed: _calcularDistanciaTienda,
                ),
            ],
          ),
          body: Stack(
            children: [
              // Fondo con gradiente
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).primaryColor.withOpacity(0.1),
                      Colors.white,
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                  ),
                ),
              ),
              SafeArea(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    // --- Header de perfil mejorado ---
                    Card(
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).primaryColor.withOpacity(0.05),
                              Colors.white,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 55,
                                  backgroundColor: Theme.of(context)
                                      .primaryColor
                                      .withOpacity(0.15),
                                  child: Icon(
                                    Icons.person,
                                    size: 55,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.green,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              user.displayName ?? "Usuario Delicia",
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4E342E),
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              user.email ?? '',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                            // Mostrar distancia a la tienda
                            if (_distanciaKm != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: Colors.green.withOpacity(0.3),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_on,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'A ${_distanciaKm!.toStringAsFixed(1)} km de la tienda',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ] else if (_calculandoDistancia) ...[
                              const SizedBox(height: 12),
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // --- Sección de acciones rápidas ---
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        '⚡ Acciones Rápidas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4E342E),
                        ),
                      ),
                    ),

                    _buildProfileOption(
                      icon: Icons.favorite,
                      color: Colors.red,
                      title: "Mis Favoritos",
                      subtitle: "Ver tus productos guardados",
                      badge: null, // Puedes agregar contador aquí
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FavoritosScreen()),
                      ),
                    ),

                    _buildProfileOption(
                      icon: Icons.receipt_long,
                      color: Colors.teal,
                      title: "Mis Pedidos",
                      subtitle: "Ver historial de compras",
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const MisPedidosScreen()),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // --- Sección de navegación ---
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        '🗺️ Navegación',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4E342E),
                        ),
                      ),
                    ),

                    // Card especial para ir a la tienda
                    Card(
                      elevation: 4,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.brown.shade50,
                              Colors.white,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.brown.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.store,
                              color: Colors.brown,
                              size: 28,
                            ),
                          ),
                          title: const Text(
                            "🥖 Ir a la Tienda",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              const Text(
                                'Huancayo - Plaza Constitución',
                                style: TextStyle(fontSize: 12),
                              ),
                              if (_distanciaKm != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  '📏 ${_distanciaKm!.toStringAsFixed(1)} km',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 18,
                            color: Colors.brown,
                          ),
                          onTap: _mostrarOpcionesNavegacion,
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // --- Otras opciones ---
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        '⚙️ Más Opciones',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4E342E),
                        ),
                      ),
                    ),

                    _buildProfileOption(
                      icon: Icons.help_outline,
                      color: Colors.orange,
                      title: "Soporte",
                      subtitle: "Centro de ayuda y contacto",
                      onTap: () {
                        _showSnackBar('Próximamente: Pantalla de soporte');
                      },
                    ),

                    _buildProfileOption(
                      icon: Icons.settings,
                      color: Colors.blueGrey,
                      title: "Configuración",
                      subtitle: "Preferencias de la cuenta",
                      onTap: () {
                        _showSnackBar('Próximamente: Configuración');
                      },
                    ),

                    const SizedBox(height: 30),

                    // --- BOTÓN DE CERRAR SESIÓN ---
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.withOpacity(0.1),
                          child: const Icon(Icons.logout, color: Colors.red),
                        ),
                        title: const Text(
                          "Cerrar Sesión",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        subtitle: const Text("Salir de tu cuenta"),
                        trailing: const Icon(
                          Icons.arrow_forward_ios,
                          size: 18,
                          color: Colors.red,
                        ),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                              title: const Row(
                                children: [
                                  Icon(Icons.logout, color: Colors.red),
                                  SizedBox(width: 8),
                                  Text("Cerrar Sesión"),
                                ],
                              ),
                              content: const Text(
                                "¿Estás seguro que quieres salir de tu cuenta?",
                              ),
                              actions: [
                                TextButton(
                                  child: const Text("Cancelar"),
                                  onPressed: () => Navigator.pop(ctx),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text("Sí, salir"),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    authProvider.logout(context);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? badge,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(icon, color: color),
        ),
        title: Row(
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.grey[400],
        ),
        onTap: onTap,
      ),
    );
  }
}