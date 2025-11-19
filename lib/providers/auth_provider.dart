import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geoflutterfire2/geoflutterfire2.dart';
import 'package:provider/provider.dart';

import '../services/firebase_location_service.dart';
import '../screens/splash_screen.dart';
import 'cart_provider.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GeoFlutterFire _geo = GeoFlutterFire();

  User? _user;
  String? _userRole;
  String? _userName;
  String? _userPhone;

  List<String> _favorites = [];
  bool _isLoading = false;
  bool _showLocation = true;

  Timer? _locationTimer;
  StreamSubscription<User?>? _authListener;

  CartProvider? _cart;

  // ---------------------------
  // GETTERS
  // ---------------------------
  User? get user => _user;
  String? get userRole => _userRole;
  String? get userName => _userName;
  String? get userPhone => _userPhone;
  List<String> get favorites => _favorites;

  bool get isAuthenticated => _user != null;
  bool get isAdmin => _userRole == 'admin';
  bool get isLoading => _isLoading;
  bool get showLocation => _showLocation;

  // ---------------------------
  // CONSTRUCTORES
  // ---------------------------
  AuthProvider() {
    _listenAuthChanges();
  }

  AuthProvider.init(BuildContext context) {
    _cart = Provider.of<CartProvider>(context, listen: false);
    _listenAuthChanges();
  }

  void setCart(CartProvider cart) {
    _cart = cart;
  }

  // ---------------------------
  // LISTENER DE SESIÓN
  // ---------------------------
  void _listenAuthChanges() {
    _authListener?.cancel();
    _authListener = _auth.authStateChanges().listen((user) {
      _onAuthStateChanged(user);
    });
  }

  // ---------------------------
  // MANEJO DE SESIÓN
  // ---------------------------
  Future<void> _onAuthStateChanged(User? firebaseUser) async {
    _isLoading = true;
    notifyListeners();

    if (firebaseUser == null) {
      // Usuario salió
      _clearUserData();
      _stopLocationUpdates();
    } else {
      // Usuario inició
      _user = firebaseUser;
      await _fetchUserData(firebaseUser.uid);
      _startLocationUpdates();
    }

    _isLoading = false;
    notifyListeners();
  }

  void _clearUserData() {
    _user = null;
    _userRole = null;
    _userName = null;
    _userPhone = null;
    _favorites = [];
    _showLocation = true;
    _cart?.clearCart();
  }

  // ---------------------------
  // FIRESTORE: CARGAR DATOS
  // ---------------------------
  Future<void> _fetchUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();

      if (doc.exists) {
        final data = doc.data()!;

        _userRole = data['role'] ?? 'user';
        _userName = data['nombre'];
        _userPhone = data['telefono'];
        _favorites = List<String>.from(data['favorites'] ?? []);
        _showLocation = data['showLocation'] ?? true;

        // Sincroniza displayName si está vacío
        if (_user?.displayName == null && _userName != null) {
          await _user!.updateDisplayName(_userName);
        }
      } else {
        // Crear usuario nuevo
        await _firestore.collection('users').doc(uid).set({
          "email": _user?.email,
          "nombre": _user?.displayName,
          "telefono": "",
          "role": "user",
          "favorites": [],
          "showLocation": true,
        });

        _userRole = "user";
        _favorites = [];
      }
    } catch (e) {
      debugPrint("Error al cargar usuario: $e");
      _userRole = "user";
    }
  }

  // ---------------------------
  // UBICACIÓN AUTOMÁTICA
  // ---------------------------
  void _startLocationUpdates() {
    _locationTimer?.cancel();

    if (_user == null) return;
    if (!_showLocation) return;
    if (isAdmin) return;

    // Primera actualización inmediata
    FirebaseLocationService.actualizarUbicacion(_user!.uid, "cliente");

    // Cada 15s
    _locationTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_user != null && _showLocation) {
        FirebaseLocationService.actualizarUbicacion(_user!.uid, "cliente");
      }
    });
  }

  void _stopLocationUpdates() {
    _locationTimer?.cancel();
    if (_user != null) {
      FirebaseLocationService.borrarUbicacion(_user!.uid, "cliente");
    }
  }

  // ---------------------------
  // VISIBILIDAD DE UBICACIÓN
  // ---------------------------
  Future<void> toggleShowLocation(bool value) async {
    if (_user == null) return;

    _showLocation = value;
    notifyListeners();

    await _firestore.collection("users").doc(_user!.uid).update({
      "showLocation": value,
    });

    if (value) {
      _startLocationUpdates();
    } else {
      _stopLocationUpdates();
    }
  }

  // ---------------------------
  // FAVORITOS
  // ---------------------------
  Future<void> toggleFavorite(String id) async {
    if (_user == null) return;

    if (_favorites.contains(id)) {
      _favorites.remove(id);
    } else {
      _favorites.add(id);
    }

    notifyListeners();

    await _firestore.collection("users").doc(_user!.uid).update({
      "favorites": _favorites,
    });
  }

  bool isFavorite(String id) => _favorites.contains(id);

  // ---------------------------
  // REGISTRO
  // ---------------------------
  Future<String?> register(
      String nombre, String telefono, String email, String password) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await credential.user!.updateDisplayName(nombre);

      await _firestore.collection("users").doc(credential.user!.uid).set({
        "email": email,
        "nombre": nombre,
        "telefono": telefono,
        "role": "user",
        "favorites": [],
        "showLocation": true,
      });

      await _fetchUserData(credential.user!.uid);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // ---------------------------
  // LOGIN
  // ---------------------------
  Future<String?> login(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  // ---------------------------
  // LOGOUT
  // ---------------------------
  Future<void> logout(BuildContext context) async {
    try {
      _stopLocationUpdates();
      _cart?.clearCart();

      await _auth.signOut();

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const SplashScreen()),
        (_) => false,
      );
    } catch (e) {
      debugPrint("Logout error: $e");
    }
  }

  // ---------------------------
  // REFRESCAR UBICACIÓN MANUAL
  // ---------------------------
  Future<void> updateUserLocation() async {
    _startLocationUpdates();
  }
}
