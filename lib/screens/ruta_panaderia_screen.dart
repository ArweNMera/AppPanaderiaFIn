import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/constants.dart'; // Importa las coordenadas y la API Key

class RutaPanaderiaScreen extends StatefulWidget {
  const RutaPanaderiaScreen({super.key});

  @override
  State<RutaPanaderiaScreen> createState() => _RutaPanaderiaScreenState();
}

class _RutaPanaderiaScreenState extends State<RutaPanaderiaScreen> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  
  late final PolylinePoints _polylinePoints = 
      PolylinePoints(apiKey: kGoogleMapsApiKey);
  
  bool _isLoading = true;
  String _infoRuta = "Calculando ruta...";
  String? _errorDetalle; // Para mostrar detalles del error

  // Destino fijo: Panadería en Huancayo
  static const LatLng _destinoHuancayo = LatLng(kPanaderiaLat, kPanaderiaLng);

  @override
  void initState() {
    super.initState();
    _calcularRuta();
  }

  Future<void> _calcularRuta() async {
    try {
      // 1. Verificar permisos de ubicación
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _isLoading = false;
            _infoRuta = "Permiso de ubicación denegado";
          });
          return;
        }
      }

      // 2. Obtener ubicación del usuario
      debugPrint("🔍 Obteniendo ubicación del usuario...");
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
      LatLng origen = LatLng(position.latitude, position.longitude);
      
      debugPrint("📍 Ubicación obtenida: ${origen.latitude}, ${origen.longitude}");
      debugPrint("📍 Destino: ${_destinoHuancayo.latitude}, ${_destinoHuancayo.longitude}");

      // 3. Crear Marcadores (Inicio y Fin)
      setState(() {
        _markers.add(Marker(
          markerId: const MarkerId('yo'),
          position: origen,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Tu Ubicación'),
        ));
        _markers.add(Marker(
          markerId: const MarkerId('panaderia'),
          position: _destinoHuancayo,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: const InfoWindow(title: 'PanDelicia Huancayo'),
        ));
        _infoRuta = "Consultando Google Maps...";
      });

      // 4. Solicitar la Ruta a Google
      debugPrint("🗺️ Solicitando ruta a Google Directions API...");
      debugPrint("🔑 API Key: ${kGoogleMapsApiKey.substring(0, 10)}..."); // Solo primeros 10 caracteres
      
      PolylineResult result = await _polylinePoints.getRouteBetweenCoordinates(
        request: PolylineRequest(
          origin: PointLatLng(origen.latitude, origen.longitude),
          destination: PointLatLng(_destinoHuancayo.latitude, _destinoHuancayo.longitude),
          mode: TravelMode.driving,
        ),
      );

      debugPrint("📊 Resultado de la API:");
      debugPrint("   - Status: ${result.status}");
      debugPrint("   - Puntos: ${result.points.length}");
      debugPrint("   - Error Message: ${result.errorMessage}");

      // 5. Procesar resultado
      if (result.points.isNotEmpty) {
        List<LatLng> polylineCoordinates = [];
        for (var point in result.points) {
          polylineCoordinates.add(LatLng(point.latitude, point.longitude));
        }

        double distanciaKm = _calcularDistancia(origen, _destinoHuancayo);

        setState(() {
          _polylines.add(Polyline(
            polylineId: const PolylineId('ruta_huancayo'),
            color: Colors.blue,
            width: 5,
            points: polylineCoordinates,
          ));
          _isLoading = false;
          _infoRuta = "Ruta encontrada (~${distanciaKm.toStringAsFixed(1)} km)";
          _errorDetalle = null;
        });

        // 6. Ajustar la cámara para ver toda la ruta
        Future.delayed(const Duration(milliseconds: 500), () {
          LatLngBounds bounds = _boundsFromLatLngList([origen, _destinoHuancayo]);
          _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
        });

      } else {
        // ❌ NO SE ENCONTRÓ RUTA
        String errorMsg = "No se encontró una ruta.";
        String detalle = "";

        // Analizar el error
        if (result.errorMessage != null && result.errorMessage!.isNotEmpty) {
          detalle = result.errorMessage!;
          
          if (detalle.contains("REQUEST_DENIED")) {
            errorMsg = "API Key inválida o sin permisos";
            detalle = "Verifica:\n• API Key en constants.dart\n• Directions API habilitada\n• Facturación activada";
          } else if (detalle.contains("OVER_QUERY_LIMIT")) {
            errorMsg = "Límite de consultas excedido";
          } else if (detalle.contains("ZERO_RESULTS")) {
            errorMsg = "No hay ruta entre estos puntos";
          }
        } else {
          // Si no hay error específico, dibujar línea recta
          double distanciaKm = _calcularDistancia(origen, _destinoHuancayo);
          
          setState(() {
            _polylines.add(Polyline(
              polylineId: const PolylineId('ruta_directa'),
              color: Colors.orange,
              width: 3,
              patterns: [PatternItem.dash(20), PatternItem.gap(10)], // Línea punteada
              points: [origen, _destinoHuancayo],
            ));
            _isLoading = false;
            _infoRuta = "Línea directa (~${distanciaKm.toStringAsFixed(1)} km)";
            _errorDetalle = "No se pudo obtener ruta por carretera.\nMostrando línea directa.";
          });

          Future.delayed(const Duration(milliseconds: 500), () {
            LatLngBounds bounds = _boundsFromLatLngList([origen, _destinoHuancayo]);
            _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 50));
          });
          return;
        }

        setState(() {
          _isLoading = false;
          _infoRuta = errorMsg;
          _errorDetalle = detalle;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _infoRuta = "Error al calcular ruta";
        _errorDetalle = e.toString();
      });
      debugPrint("❌ Error completo: $e");
    }
  }

  double _calcularDistancia(LatLng desde, LatLng hasta) {
    return Geolocator.distanceBetween(
      desde.latitude, 
      desde.longitude, 
      hasta.latitude, 
      hasta.longitude
    ) / 1000;
  }

  LatLngBounds _boundsFromLatLngList(List<LatLng> list) {
    double? x0, x1, y0, y1;
    for (LatLng latLng in list) {
      if (x0 == null) {
        x0 = x1 = latLng.latitude;
        y0 = y1 = latLng.longitude;
      } else {
        if (latLng.latitude > x1!) x1 = latLng.latitude;
        if (latLng.latitude < x0!) x0 = latLng.latitude;
        if (latLng.longitude > y1!) y1 = latLng.longitude;
        if (latLng.longitude < y0!) y0 = latLng.longitude;
      }
    }
    return LatLngBounds(northeast: LatLng(x1!, y1!), southwest: LatLng(x0!, y0!));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ruta a la Panadería'),
        backgroundColor: const Color(0xFF4E342E),
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: _destinoHuancayo,
                    zoom: 12,
                  ),
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  onMapCreated: (controller) {
                    _mapController = controller;
                  },
                ),
          
          // Tarjeta de información inferior
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "PanDelicia - Sede Huancayo",
                      style: TextStyle(
                        fontWeight: FontWeight.bold, 
                        fontSize: 16, 
                        color: Colors.brown[800]
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _infoRuta, 
                      style: TextStyle(
                        color: _errorDetalle != null ? Colors.red[700] : Colors.grey,
                        fontWeight: _errorDetalle != null ? FontWeight.w600 : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (_errorDetalle != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _errorDetalle!,
                        style: const TextStyle(fontSize: 12, color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}