import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import '../utils/constants.dart'; // Asegúrate que contenga tu API Key

class MapaTrackingScreen extends StatefulWidget {
  final String pedidoId; // ID del pedido a rastrear

  const MapaTrackingScreen({super.key, required this.pedidoId});

  @override
  State<MapaTrackingScreen> createState() => _MapaTrackingScreenState();
}

class _MapaTrackingScreenState extends State<MapaTrackingScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  GoogleMapController? _mapController;
  StreamSubscription<QuerySnapshot>? _ubicacionesSub;

  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};

  String _estadoTexto = 'Cargando ubicaciones...';
  double? _ultimaDistanciaKm;
  double _avgSpeedKmh = 25.0; // Velocidad promedio en Huancayo (ciudad andina)

  // ✅ Inicialización con apiKey
  late final PolylinePoints _polylinePoints =
      PolylinePoints(apiKey: kGoogleMapsApiKey);

  // 📍 Cámara inicial centrada en Huancayo (Plaza Constitución)
  static const CameraPosition _initialCamera = CameraPosition(
    target: LatLng(kPanaderiaLat, kPanaderiaLng), 
    zoom: 14, // Zoom apropiado para ver la ciudad de Huancayo
  );

  @override
  void initState() {
    super.initState();
    _listenUbicacionesForPedido();
    _fetchPanaderiaOnce();
  }

  @override
  void dispose() {
    _ubicacionesSub?.cancel();
    super.dispose();
  }

  /// Escucha las ubicaciones filtradas por pedidoId
  void _listenUbicacionesForPedido() {
    final q = _db.collection('ubicaciones').where('pedidoId', isEqualTo: widget.pedidoId);
    _ubicacionesSub = q.snapshots().listen((snapshot) {
      _onUbicacionesSnapshot(snapshot.docs);
    }, onError: (err) {
      debugPrint('❌ Error escuchando ubicaciones: $err');
      if(mounted) setState(() => _estadoTexto = 'Error al escuchar ubicaciones');
    });
  }

  /// Obtiene la ubicación de la panadería (si existe en Firebase)
  Future<void> _fetchPanaderiaOnce() async {
    try {
      final doc = await _db.collection('ubicaciones').doc('panaderia_huancayo').get();
      
      LatLng panaderiaPos;
      
      if (doc.exists) {
        final data = doc.data()!;
        if (data['lat'] != null && data['lng'] != null) {
          panaderiaPos = LatLng(data['lat'], data['lng']);
          debugPrint('📍 Panadería desde Firebase: ${panaderiaPos.latitude}, ${panaderiaPos.longitude}');
        } else {
          // Usar coordenadas por defecto de Huancayo
          panaderiaPos = const LatLng(kPanaderiaLat, kPanaderiaLng);
          debugPrint('📍 Panadería desde constants: $kPanaderiaLat, $kPanaderiaLng');
        }
      } else {
        // Si no existe en Firebase, usar coordenadas de constants.dart
        panaderiaPos = const LatLng(kPanaderiaLat, kPanaderiaLng);
        debugPrint('📍 Panadería (default Huancayo): $kPanaderiaLat, $kPanaderiaLng');
      }

      final m = Marker(
        markerId: const MarkerId('panaderia'),
        position: panaderiaPos,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        infoWindow: const InfoWindow(
          title: '🥖 PanDelicia',
          snippet: 'Huancayo - Plaza Constitución',
        ),
      );
      
      if (mounted) setState(() => _markers.add(m));
    } catch (e) {
      debugPrint('❌ Error fetchPanaderia: $e');
      // Fallback: agregar marcador por defecto
      if (mounted) {
        setState(() {
          _markers.add(Marker(
            markerId: const MarkerId('panaderia'),
            position: const LatLng(kPanaderiaLat, kPanaderiaLng),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: const InfoWindow(
              title: '🥖 PanDelicia',
              snippet: 'Huancayo',
            ),
          ));
        });
      }
    }
  }

  /// Procesa los cambios en las ubicaciones (cliente, delivery)
  Future<void> _onUbicacionesSnapshot(List<QueryDocumentSnapshot> docs) async {
    Marker? clienteMarker;
    Marker? deliveryMarker;
    LatLng? clientePos;
    LatLng? deliveryPos;

    for (var d in docs) {
      final data = d.data() as Map<String, dynamic>;
      if (data['lat'] == null || data['lng'] == null) continue;

      final lat = (data['lat'] is num) ? (data['lat'] as num).toDouble() : double.tryParse('${data['lat']}');
      final lng = (data['lng'] is num) ? (data['lng'] as num).toDouble() : double.tryParse('${data['lng']}');
      if (lat == null || lng == null) continue;

      final tipo = (data['tipo'] ?? '').toString().toLowerCase();
      final pos = LatLng(lat, lng);

      if (tipo == 'cliente') {
        clientePos = pos;
        clienteMarker = Marker(
          markerId: const MarkerId('cliente'),
          position: pos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: '📍 Cliente'),
        );
        debugPrint('👤 Cliente en: ${pos.latitude}, ${pos.longitude}');
      } else if (tipo == 'delivery') {
        deliveryPos = pos;
        deliveryMarker = Marker(
          markerId: const MarkerId('delivery'),
          position: pos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: const InfoWindow(title: '🛵 Delivery'),
        );
        debugPrint('🛵 Delivery en: ${pos.latitude}, ${pos.longitude}');
      } else if (tipo == 'panaderia') {
        // Si viene de Firebase, actualizar marcador de panadería
        final panMarker = Marker(
          markerId: const MarkerId('panaderia'),
          position: pos,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(
            title: '🥖 PanDelicia',
            snippet: 'Huancayo',
          ),
        );
        if (mounted) {
          setState(() {
            _markers.removeWhere((m) => m.markerId.value == 'panaderia');
            _markers.add(panMarker);
          });
        }
      }
    }

    // Mantener el marcador de la panadería y actualizar cliente/delivery
    final newMarkers = Set<Marker>.from(
      _markers.where((m) => m.markerId.value == 'panaderia')
    );
    if (clienteMarker != null) newMarkers.add(clienteMarker);
    if (deliveryMarker != null) newMarkers.add(deliveryMarker);

    final newPolylines = <Polyline>{};
    double? distanceKm;
    
    // Dibujar ruta entre delivery y cliente
    if (deliveryPos != null && clientePos != null) {
      final poly = await _createRoutePolyline(
        'delivery_a_cliente',
        deliveryPos,
        clientePos,
        Colors.green,
      );
      newPolylines.add(poly);

      distanceKm = _distanceBetweenKm(deliveryPos, clientePos);
      _ultimaDistanciaKm = distanceKm;
      final etaMinutes = _estimateEtaMinutes(distanceKm, _avgSpeedKmh);
      
      if (mounted) {
        setState(() {
          _estadoTexto = '🛵 Delivery a ${distanceKm!.toStringAsFixed(2)} km del cliente — ETA ~ ${etaMinutes.toStringAsFixed(0)} min';
        });
      }
    } 
    // Si solo hay cliente, mostrar ruta desde panadería al cliente
    else if (clientePos != null) {
      const panaderiaPos = LatLng(kPanaderiaLat, kPanaderiaLng);
      final poly = await _createRoutePolyline(
        'panaderia_a_cliente',
        panaderiaPos,
        clientePos,
        Colors.blue.withOpacity(0.7),
      );
      newPolylines.add(poly);
      
      distanceKm = _distanceBetweenKm(panaderiaPos, clientePos);
      if (mounted) {
        setState(() => _estadoTexto = '📦 Pedido pendiente — Cliente a ${distanceKm!.toStringAsFixed(2)} km');
      }
    } else {
      if (mounted) setState(() => _estadoTexto = '⏳ Esperando ubicaciones del pedido...');
    }

    if (mounted) {
      setState(() {
        _markers = newMarkers;
        _polylines = newPolylines.toSet();
      });
    }

    // Enfocar la cámara en el delivery o cliente
    final target = deliveryPos ?? clientePos;
    if (_mapController != null && target != null) {
      _mapController!.animateCamera(CameraUpdate.newLatLngZoom(target, 15));
    }
  }

  /// Crea una polyline entre dos puntos usando Google Directions API
  Future<Polyline> _createRoutePolyline(
    String id, 
    LatLng origen, 
    LatLng destino, 
    Color color,
  ) async {
    PolylineResult result = await _polylinePoints.getRouteBetweenCoordinates(
      request: PolylineRequest(
        origin: PointLatLng(origen.latitude, origen.longitude),
        destination: PointLatLng(destino.latitude, destino.longitude),
        mode: TravelMode.driving,
      ),
    );

    List<LatLng> polylineCoordinates = [];
    
    if (result.points.isNotEmpty) {
      for (var point in result.points) {
        polylineCoordinates.add(LatLng(point.latitude, point.longitude));
      }
      debugPrint('✅ Ruta obtenida: ${result.points.length} puntos');
    } else {
      // Fallback: Línea recta si la API falla
      polylineCoordinates.add(origen);
      polylineCoordinates.add(destino);
      debugPrint('⚠️ API sin puntos, usando línea recta. Status: ${result.status}');
    }

    return Polyline(
      polylineId: PolylineId(id),
      points: polylineCoordinates,
      color: color,
      width: 5,
    );
  }

  /// Calcula la distancia entre dos puntos (Haversine)
  double _distanceBetweenKm(LatLng a, LatLng b) {
    const R = 6371; // Radio de la Tierra en km
    final lat1 = _deg2rad(a.latitude);
    final lat2 = _deg2rad(b.latitude);
    final dLat = _deg2rad(b.latitude - a.latitude);
    final dLon = _deg2rad(b.longitude - a.longitude);

    final hav = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(hav), sqrt(1 - hav));
    return R * c;
  }

  double _deg2rad(double deg) => deg * pi / 180.0;

  /// Estima el tiempo de llegada en minutos
  double _estimateEtaMinutes(double distanceKm, double avgKmh) {
    if (avgKmh <= 0) return double.infinity;
    final hours = distanceKm / avgKmh;
    return hours * 60.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🛵 Seguimiento en tiempo real'),
        backgroundColor: Colors.brown.shade700,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialCamera,
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            mapType: MapType.normal,
            onMapCreated: (c) => _mapController = c,
          ),
          
          // Panel de información superior
          Positioned(
            top: 14,
            left: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black12, 
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _estadoTexto, 
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (_ultimaDistanciaKm != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '📏 ${_ultimaDistanciaKm!.toStringAsFixed(2)} km',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Leyenda inferior
          Positioned(
            bottom: 20,
            left: 12,
            right: 12,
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
                  _buildLegendItem('🥖', 'Panadería', Colors.red),
                  _buildLegendItem('🛵', 'Delivery', Colors.green),
                  _buildLegendItem('📍', 'Cliente', Colors.blue),
                ],
              ),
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
            color: color.withOpacity(0.8),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}