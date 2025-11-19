import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geoflutterfire2/geoflutterfire2.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';

class UsersNearbyTab extends StatefulWidget {
  const UsersNearbyTab({super.key});

  @override
  State<UsersNearbyTab> createState() => _UsersNearbyTabState();
}

class _UsersNearbyTabState extends State<UsersNearbyTab> {
  final GeoFlutterFire _geo = GeoFlutterFire();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  GoogleMapController? _mapController;
  Stream<List<DocumentSnapshot>>? _stream;
  Set<Marker> _markers = {};

  // 📍 Centro por defecto en Huancayo (PanDelicia)
  LatLng _center = const LatLng(kPanaderiaLat, kPanaderiaLng);
  double _radius = 20; // Radio de búsqueda en KM
  bool _isLoadingLocation = true;
  String _statusText = 'Obteniendo ubicación...';
  int _userCount = 0;

  // 🥖 Marcador fijo de la panadería
  static const LatLng _panaderiaPos = LatLng(kPanaderiaLat, kPanaderiaLng);

  @override
  void initState() {
    super.initState();
    _addPanaderiaMarker(); // Agregar marcador de la tienda
    _centerUserLocation();
  }

  /// Agrega el marcador fijo de la panadería
  void _addPanaderiaMarker() {
    final panaderiaMarker = Marker(
      markerId: const MarkerId('panaderia_huancayo'),
      position: _panaderiaPos,
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      infoWindow: const InfoWindow(
        title: '🥖 PanDelicia',
        snippet: 'Huancayo - Plaza Constitución',
      ),
      zIndex: 999, // Asegura que esté encima de otros marcadores
    );

    setState(() {
      _markers.add(panaderiaMarker);
    });
  }

  /// Centra el mapa en la ubicación actual del usuario
  Future<void> _centerUserLocation() async {
    try {
      // Verificar permisos
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _isLoadingLocation = false;
            _statusText = 'Permiso de ubicación denegado. Mostrando Huancayo.';
          });
          _startSearch(null);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _isLoadingLocation = false;
          _statusText = 'Permiso permanentemente denegado. Usando Huancayo.';
        });
        _startSearch(null);
        return;
      }

      // Obtener ubicación actual
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );

      // Calcular distancia a la panadería
      double distanciaAPanaderia = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        kPanaderiaLat,
        kPanaderiaLng,
      ) / 1000; // Convertir a km

      setState(() {
        _center = LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
        _statusText = 'Ubicación obtenida. Estás a ${distanciaAPanaderia.toStringAsFixed(1)} km de la tienda.';
      });

      // Agregar marcador de "Mi ubicación"
      _addUserLocationMarker(position);

      // Animar cámara a la ubicación del usuario
      if (_mapController != null) {
        _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(_center, 14),
        );
      }

      _startSearch(position);
    } catch (e) {
      debugPrint("❌ Error obteniendo ubicación: $e");
      setState(() {
        _isLoadingLocation = false;
        _statusText = 'No se pudo obtener tu ubicación. Mostrando Huancayo.';
      });
      _startSearch(null);
    }
  }

  /// Agrega marcador de la ubicación del usuario
  void _addUserLocationMarker(Position position) {
    final userMarker = Marker(
      markerId: const MarkerId('mi_ubicacion'),
      position: LatLng(position.latitude, position.longitude),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
      infoWindow: const InfoWindow(
        title: '📍 Tu ubicación',
      ),
      zIndex: 998,
    );

    setState(() {
      _markers.add(userMarker);
    });
  }

  /// Inicia la búsqueda GeoQuery
  void _startSearch(Position? position) {
    double lat = position?.latitude ?? _center.latitude;
    double lng = position?.longitude ?? _center.longitude;

    GeoFirePoint centerPoint = _geo.point(latitude: lat, longitude: lng);

    var collectionRef = _firestore
        .collection('users')
        .where('showLocation', isEqualTo: true);

    setState(() {
      _stream = _geo
          .collection(collectionRef: collectionRef)
          .within(center: centerPoint, radius: _radius, field: 'location');
    });
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  /// Actualiza los marcadores de usuarios en el mapa
  void _updateMarkers(List<DocumentSnapshot> documents, String currentUserId) {
    // Mantener los marcadores fijos (panadería y mi ubicación)
    Set<Marker> markers = Set<Marker>.from(
      _markers.where((m) =>
          m.markerId.value == 'panaderia_huancayo' ||
          m.markerId.value == 'mi_ubicacion'),
    );

    int count = 0;

    for (var doc in documents) {
      final data = doc.data() as Map<String, dynamic>;
      if (doc.id == currentUserId) continue;

      if (data['location'] == null || data['location']['geopoint'] == null) {
        continue;
      }

      final GeoPoint point = data['location']['geopoint'];
      final latLng = LatLng(point.latitude, point.longitude);

      // Calcular distancia desde tu ubicación
      double distancia = Geolocator.distanceBetween(
        _center.latitude,
        _center.longitude,
        point.latitude,
        point.longitude,
      ) / 1000; // km

      markers.add(
        Marker(
          markerId: MarkerId(doc.id),
          position: latLng,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(
            title: '👤 ${data['nombre'] ?? 'Usuario'}',
            snippet: '${distancia.toStringAsFixed(1)} km de ti',
          ),
        ),
      );
      count++;
    }

    if (mounted) {
      setState(() {
        _markers = markers;
        _userCount = count;
      });
    }
  }

  /// Cambia el radio de búsqueda
  void _changeRadius(double newRadius) {
    setState(() {
      _radius = newRadius;
    });
    _centerUserLocation(); // Re-ejecutar búsqueda
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final bool isVisible = authProvider.showLocation;
    final String currentUserId = authProvider.user?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('👥 Usuarios Cercanos'),
        backgroundColor: Colors.brown.shade700,
        foregroundColor: Colors.white,
        actions: [
          // Botón para centrar en la tienda
          IconButton(
            icon: const Icon(Icons.store),
            tooltip: 'Ver tienda',
            onPressed: () {
              _mapController?.animateCamera(
                CameraUpdate.newLatLngZoom(_panaderiaPos, 15),
              );
            },
          ),
          // Botón para centrar en mi ubicación
          IconButton(
            icon: const Icon(Icons.my_location),
            tooltip: 'Mi ubicación',
            onPressed: _centerUserLocation,
          ),
        ],
      ),
      body: Column(
        children: [
          // 🗺️ MAPA
          Expanded(
            flex: 2,
            child: Stack(
              children: [
                GoogleMap(
                  onMapCreated: _onMapCreated,
                  initialCameraPosition: CameraPosition(
                    target: _center,
                    zoom: 13.0,
                  ),
                  markers: _markers,
                  myLocationEnabled: false, // Usamos marcador personalizado
                  myLocationButtonEnabled: false,
                  mapType: MapType.normal,
                ),
                // Panel de estado superior
                Positioned(
                  top: 10,
                  left: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isLoadingLocation)
                          const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                              SizedBox(width: 8),
                              Text('Obteniendo ubicación...'),
                            ],
                          )
                        else
                          Text(
                            _statusText,
                            style: const TextStyle(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                      ],
                    ),
                  ),
                ),
                // Leyenda inferior
                Positioned(
                  bottom: 10,
                  left: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildLegendItem('🥖', 'Tienda', Colors.red),
                        _buildLegendItem('📍', 'Yo', Colors.blue),
                        _buildLegendItem('👤', 'Usuarios', Colors.green),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 📋 LISTA DE USUARIOS
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Encabezado con control de radio
                Container(
                  padding: const EdgeInsets.all(16.0),
                  color: Colors.brown.shade50,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Usuarios encontrados: $_userCount",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (!isVisible)
                            const Icon(Icons.visibility_off, color: Colors.red),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Text('Radio: '),
                          Expanded(
                            child: Slider(
                              value: _radius,
                              min: 5,
                              max: 50,
                              divisions: 9,
                              label: '${_radius.toInt()} km',
                              activeColor: Colors.brown,
                              onChanged: _changeRadius,
                            ),
                          ),
                          Text(
                            '${_radius.toInt()} km',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Alerta si la ubicación está oculta
                if (!isVisible)
                  Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.warning_amber, color: Colors.red),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tu ubicación está oculta. Actívala en tu perfil para ver otros usuarios.',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Lista de usuarios
                Expanded(
                  child: StreamBuilder<List<DocumentSnapshot>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline, size: 48, color: Colors.red),
                              const SizedBox(height: 8),
                              Text('Error: ${snapshot.error}'),
                            ],
                          ),
                        );
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty || !isVisible) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.person_search, size: 64, color: Colors.grey[400]),
                              const SizedBox(height: 16),
                              Text(
                                'No se encontraron usuarios cerca',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Intenta aumentar el radio de búsqueda',
                                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                              ),
                            ],
                          ),
                        );
                      }

                      final documents = snapshot.data!;
                      _updateMarkers(documents, currentUserId);

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: documents.length,
                        itemBuilder: (context, index) {
                          final doc = documents[index];
                          final data = doc.data() as Map<String, dynamic>;
                          if (doc.id == currentUserId) return const SizedBox.shrink();

                          // Calcular distancia
                          final GeoPoint point = data['location']['geopoint'];
                          double distancia = Geolocator.distanceBetween(
                            _center.latitude,
                            _center.longitude,
                            point.latitude,
                            point.longitude,
                          ) / 1000;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            elevation: 2,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green.shade100,
                                child: const Icon(Icons.person, color: Colors.green),
                              ),
                              title: Text(
                                data['nombre'] ?? data['email'] ?? 'Usuario',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '📍 A ${distancia.toStringAsFixed(1)} km de ti',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.location_on, color: Colors.red),
                                onPressed: () {
                                  // Centrar en este usuario en el mapa
                                  final latLng = LatLng(point.latitude, point.longitude);
                                  _mapController?.animateCamera(
                                    CameraUpdate.newLatLngZoom(latLng, 16),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String emoji, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}