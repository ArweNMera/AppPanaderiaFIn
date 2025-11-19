import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart'; // ⭐ NUEVO

import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'package:pandelicia/providers/auth_provider.dart';
import 'package:pandelicia/providers/cart_provider.dart';

// --- GOOGLE MAPS ---
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'package:google_maps_flutter_android/google_maps_flutter_android.dart';

Future<void> main() async {
  // ⭐ NUEVO: Preservar el splash nativo mientras se inicializa
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Inicializar Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // --- Fix estable para Google Maps en Android ---
  final GoogleMapsFlutterPlatform mapsImplementation = GoogleMapsFlutterPlatform.instance;
  if (mapsImplementation is GoogleMapsFlutterAndroid) {
    mapsImplementation.initializeWithRenderer(AndroidMapRenderer.latest);
  }
  // --------------------------------------------------

  runApp(const PanDeliciaApp());
}

class PanDeliciaApp extends StatelessWidget {
  const PanDeliciaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // 1. Primero el carrito — otros providers pueden depender de él.
        ChangeNotifierProvider(
          create: (_) => CartProvider(),
        ),

        // 2. AuthProvider depende del CartProvider
        ChangeNotifierProxyProvider<CartProvider, AuthProvider>(
          create: (context) => AuthProvider.init(context),
          update: (context, cart, previousAuth) {
            previousAuth?.setCart(cart);
            return previousAuth ?? AuthProvider.init(context);
          },
        ),
      ],

      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'PanDelicia',

        theme: ThemeData(
          scaffoldBackgroundColor: const Color(0xFFF4F1ED),
          primaryColor: const Color(0xFF2E2A26),
          fontFamily: 'Georgia',
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF2E2A26),
          ),
          useMaterial3: true,
        ),

        home: const SplashScreen(),
      ),
    );
  }
}