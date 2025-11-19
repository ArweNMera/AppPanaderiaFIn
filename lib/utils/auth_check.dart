import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
// --- CORREGIDO para usar la ruta que me diste ---
import '../screens/login_screen.dart'; 

/// Un helper de "muro de autenticación".
///
/// Comprueba si el usuario está autenticado.
/// Si lo está, ejecuta [onAuthenticated].
/// Si NO lo está (es invitado), lo envía a [LoginScreen].
void checkAuth(BuildContext context, VoidCallback onAuthenticated) {
  final authProvider = Provider.of<AuthProvider>(context, listen: false);

  if (authProvider.isAuthenticated) {
    // El usuario está logueado, ejecuta la acción (ej. añadir al carrito)
    onAuthenticated();
  } else {
    // El usuario es un invitado, le pedimos que inicie sesión
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }
}