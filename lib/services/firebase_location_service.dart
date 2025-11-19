// lib/services/firebase_location_service.dart
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'location_service.dart';
import 'package:flutter/foundation.dart' show debugPrint;

class FirebaseLocationService {
  static final _db = FirebaseFirestore.instance;

  /// -----------------------------------------------------
  /// 🔹 MÉTODO GENERAL (sin pedidoId)
  /// -----------------------------------------------------
  static Future<void> actualizarUbicacion(
    String userId,
    String tipo,
  ) async {
    if (!_tipoValido(tipo)) {
      debugPrint("Tipo inválido: $tipo");
      return;
    }

    try {
      final Position pos = await LocationService.getCurrentLocation();

      final docId = '${tipo}_$userId';

      await _db.collection('ubicaciones').doc(docId).set({
        'lat': pos.latitude,
        'lng': pos.longitude,
        'tipo': tipo,
        'uid': userId,
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("FirebaseLocationService.actualizarUbicacion ERROR: $e");
    }
  }

  /// -----------------------------------------------------
  /// 🔹 Actualizar una sola vez (opcional pedidoId)
  /// -----------------------------------------------------
  static Future<void> actualizarUbicacionOnce(
    String userId,
    String tipo, {
    String? pedidoId,
  }) async {
    if (!_tipoValido(tipo)) {
      throw Exception('Tipo inválido: $tipo');
    }

    try {
      final Position pos = await LocationService.getCurrentLocation();

      final docId = '${tipo}_$userId';

      final data = {
        'lat': pos.latitude,
        'lng': pos.longitude,
        'tipo': tipo,
        'uid': userId,
        'timestamp': FieldValue.serverTimestamp(),
      };

      if (pedidoId != null) {
        data['pedidoId'] = pedidoId;
      }

      await _db.collection('ubicaciones').doc(docId).set(data, SetOptions(merge: true));
    } catch (e) {
      debugPrint("FirebaseLocationService.actualizarUbicacionOnce ERROR: $e");
    }
  }

  /// -----------------------------------------------------
  /// 🔹 ACTUALIZACIÓN EN TIEMPO REAL (tracking del delivery)
  /// -----------------------------------------------------
  static StreamSubscription<Position> startLiveUpdates(
    String userId,
    String tipo, {
    String? pedidoId,
    int distanceFilterMeters = 10,
    int intervalSeconds = 5,
  }) {
    if (!_tipoValido(tipo)) {
      throw Exception('Tipo inválido: $tipo');
    }

    final positionStream = Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: distanceFilterMeters,
      ),
    );

    DateTime lastSent = DateTime.fromMillisecondsSinceEpoch(0);

    final sub = positionStream.listen((pos) async {
      final now = DateTime.now();

      // Limitar frecuencia de subida
      if (now.difference(lastSent).inSeconds < intervalSeconds) return;

      lastSent = now;

      try {
        final docId = '${tipo}_$userId';

        final data = {
          'lat': pos.latitude,
          'lng': pos.longitude,
          'tipo': tipo,
          'uid': userId,
          'timestamp': FieldValue.serverTimestamp(),
        };
        if (pedidoId != null) data['pedidoId'] = pedidoId;

        await _db.collection('ubicaciones').doc(docId).set(
              data,
              SetOptions(merge: true),
            );
      } catch (e) {
        debugPrint("FirebaseLocationService.startLiveUpdates ERROR: $e");
      }
    }, onError: (err) {
      debugPrint("Stream ERROR: $err");
    });

    return sub;
  }

  /// -----------------------------------------------------
  /// 🔹 Borrar ubicación (cerrar sesión o desactivar)
  /// -----------------------------------------------------
  static Future<void> borrarUbicacion(String userId, String tipo) async {
    if (!_tipoValido(tipo)) return;

    try {
      final docId = '${tipo}_$userId';
      await _db.collection('ubicaciones').doc(docId).delete();
    } catch (e) {
      debugPrint("FirebaseLocationService.borrarUbicacion ERROR: $e");
    }
  }

  /// -----------------------------------------------------
  /// 🔹 Ubicación fija de la panadería
  /// -----------------------------------------------------
  static Future<void> setearUbicacionPanaderia({
    required double lat,
    required double lng,
    String docId = 'panaderia',
  }) async {
    try {
      await _db.collection('ubicaciones').doc(docId).set({
        'lat': lat,
        'lng': lng,
        'tipo': 'panaderia',
        'timestamp': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint("FirebaseLocationService.setearUbicacionPanaderia ERROR: $e");
    }
  }

  /// -----------------------------------------------------
  /// 🔹 Validación de tipo
  /// -----------------------------------------------------
  static bool _tipoValido(String tipo) {
    return tipo == 'cliente' ||
        tipo == 'delivery' ||
        tipo == 'panaderia';
  }
}
