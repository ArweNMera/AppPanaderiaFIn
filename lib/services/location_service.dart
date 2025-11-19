import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Obtiene la ubicación actual del usuario con manejo completo de permisos.
  static Future<Position> getCurrentLocation() async {
    // 1. Verificar si el GPS está activado
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('El GPS está desactivado. Actívalo e inténtalo de nuevo.');
    }

    // 2. Verificar permisos
    LocationPermission permission = await Geolocator.checkPermission();

    // Si están negados, pedirlos
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permiso de ubicación denegado por el usuario.');
      }
    }

    // Si están negados permanentemente
    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'El permiso de ubicación está bloqueado permanentemente.\n'
        'Ve a Configuración → Aplicaciones → Permisos y actívalo.',
      );
    }

    // 3. Todo OK → obtener la ubicación con alta precisión
    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// 🔄 OPCIONAL: Permite escuchar la ubicación en tiempo real (por ejemplo para delivery)
  static Stream<Position> getLiveLocationStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 10, // Notificar cada 10 metros
      ),
    );
  }

  /// 🧭 OPCIONAL: Verificar rápidamente permisos sin lanzar excepciones
  static Future<bool> hasLocationPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }
}
