import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart'; // ⭐ NUEVO
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  bool _isVisible = false;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    
    // ⭐ NUEVO: Remover el splash nativo cuando Flutter esté listo
    FlutterNativeSplash.remove();
    
    // Configurar animación de escala
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );
    
    // Iniciar animaciones
    _startAnimations();
    
    // Navegar después de 3 segundos
    _startTimer();
  }

  void _startAnimations() {
    // Fade-in
    Timer(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _isVisible = true;
        });
      }
    });
    
    // Scale animation
    Timer(const Duration(milliseconds: 200), () {
      if (mounted) {
        _scaleController.forward();
      }
    });
  }

  void _startTimer() {
    Timer(const Duration(seconds: 3), _goToHome);
  }

  void _goToHome() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const HomeScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;
          
          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );
          
          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color warmBackground = Theme.of(context).scaffoldBackgroundColor;
    final Color primaryText = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: warmBackground,
      body: Center(
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 1500),
          opacity: _isVisible ? 1.0 : 0.0,
          curve: Curves.easeIn,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 🥖 Logo Principal
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 120,
                    height: 120,
                    // Si tu logo es PNG transparente, usa esto:
                    errorBuilder: (context, error, stackTrace) {
                      // Fallback si no encuentra la imagen
                      return Icon(
                        Icons.bakery_dining,
                        size: 120,
                        color: primaryText,
                      );
                    },
                  ),
                ),
                
                const SizedBox(height: 32),
                
                // 📝 Nombre de la App
                Text(
                  "PanDelicia",
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Georgia',
                    color: primaryText,
                    letterSpacing: 1.2,
                  ),
                ),
                
                const SizedBox(height: 8),
                
                // 📍 Subtítulo
                Text(
                  "Huancayo - Plaza Constitución",
                  style: TextStyle(
                    fontSize: 14,
                    color: primaryText.withOpacity(0.6),
                    letterSpacing: 0.5,
                  ),
                ),
                
                const SizedBox(height: 60),
                
                // ⏳ Indicador de Carga
                SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      primaryText.withOpacity(0.3),
                    ),
                  ),
                ),
                
                const SizedBox(height: 16),
                
                // 💬 Texto de Carga
                Text(
                  "Cargando deliciosos panes...",
                  style: TextStyle(
                    fontSize: 12,
                    color: primaryText.withOpacity(0.4),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}